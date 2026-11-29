#include "WeChatOcrOptimize.h"

#include <QCoreApplication>
#include <QDebug>
#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <QThreadPool>

#include <shellapi.h>
#include <tlhelp32.h>

namespace {

// 脚本目录（相对程序目录）、脚本文件名与任务计划名称
const char kScriptSubDir[] = "assets/script";
const char kDisableScriptName[] = "disable_wechat_ocr.bat";
const char kRestoreScriptName[] = "restore_wechat_ocr.bat";
const char kHiddenLauncherName[] = "run_hidden.vbs";
const char kTaskName[] = "EasyTouch_WeChatOcrDisable";
const char kTaskLauncherVersion[] = "vbs-1";
const char kTaskLauncherMarkerName[] = ".wechat_ocr_task_vbs";
// 单个外部程序（脚本 / schtasks）的最长等待时间
const DWORD kProcessTimeoutMs = 120000;

// 禁用脚本：微信运行中则跳过，否则将 WeChatOcr 清空重建为空白文件夹并拒绝所有账户写入
// 退出码：0 = 完成或跳过，1 = 失败，2 = 需要管理员权限
const char kDisableScript[] = R"BAT(@echo off
setlocal EnableExtensions EnableDelayedExpansion
rem EasyTouch : disable the WeChat image viewer OCR plugin

set "SCRIPT_DIR=%~dp0"
if "%SCRIPT_DIR:~-1%"=="\" set "SCRIPT_DIR=%SCRIPT_DIR:~0,-1%"
set "LOG_DIR=%SCRIPT_DIR%\log"
if not exist "%LOG_DIR%" md "%LOG_DIR%" >nul 2>&1
set "LOG_FILE=%LOG_DIR%\WeChatOcrDisable.txt"
if exist "%LOG_FILE%" for %%F in ("%LOG_FILE%") do if %%~zF GTR 1048576 del /f /q "%LOG_FILE%" >nul 2>&1

call :log "disable start"

tasklist /FI "IMAGENAME eq Weixin.exe" /NH 2>nul | find /I "Weixin.exe" >nul
if not errorlevel 1 (
    call :log "Weixin.exe is running, skip"
    goto :ok
)

set "OCR_DIR=%APPDATA%\Tencent\xwechat\XPlugin\Plugins\WeChatOcr"
if exist "%OCR_DIR%" (
    set "EMPTY=1"
    for /f "delims=" %%A in ('dir /a /b "%OCR_DIR%" 2^>nul') do set "EMPTY=0"
    if "!EMPTY!"=="0" (
        call :log "remove the non empty folder"
        call :forceRemove "%OCR_DIR%"
        if exist "%OCR_DIR%" (
            call :log "error : failed to remove the folder"
            goto :fail
        )
    )
)

if not exist "%OCR_DIR%" md "%OCR_DIR%" >nul 2>&1
if not exist "%OCR_DIR%" (
    call :log "error : failed to create the folder"
    goto :fail
)

icacls "%OCR_DIR%" /deny "*S-1-1-0:(OI)(CI)(DE,DC,WD,AD,WA,WEA)" "*S-1-5-32-544:(OI)(CI)(DE,DC,WD,AD,WA,WEA)" "*S-1-5-18:(OI)(CI)(DE,DC,WD,AD,WA,WEA)" "*S-1-5-32-545:(OI)(CI)(DE,DC,WD,AD,WA,WEA)" /c /q >nul 2>&1
call :log "deny write access for all accounts"

rem 写入探针文件验证目录是否真的不可写
del /f /q "%OCR_DIR%\easytouch.tmp" >nul 2>&1
copy /y nul "%OCR_DIR%\easytouch.tmp" >nul 2>&1
if exist "%OCR_DIR%\easytouch.tmp" (
    del /f /q "%OCR_DIR%\easytouch.tmp" >nul 2>&1
    call :log "error : the folder is still writable, need administrator"
    goto :needadmin
)
call :log "the folder is protected"

:ok
call :log "disable end (ok)"
endlocal
exit /b 0

:needadmin
call :log "disable end (need administrator)"
endlocal
exit /b 2

:fail
call :log "disable end (failed)"
endlocal
exit /b 1

:forceRemove
attrib -r -s -h "%~1" /s /d >nul 2>&1
takeown /f "%~1" /r /d y >nul 2>&1
icacls "%~1" /reset /t /c /q >nul 2>&1
icacls "%~1" /remove:d "*S-1-1-0" "*S-1-5-32-544" "*S-1-5-18" "*S-1-5-32-545" /t /c /q >nul 2>&1
icacls "%~1" /grant "*S-1-1-0:(OI)(CI)F" /t /c /q >nul 2>&1
rd /s /q "%~1" >nul 2>&1
exit /b 0

:log
set "LOGLINE=[%DATE% %TIME%] %~1"
>>"%LOG_FILE%" echo !LOGLINE!
exit /b 0
)BAT";

// 取消禁用脚本：删除空白 WeChatOcr 文件夹，退出码：0 = 完成，1 = 失败
const char kRestoreScript[] = R"BAT(@echo off
setlocal EnableExtensions EnableDelayedExpansion
rem EasyTouch : remove the empty WeChatOcr folder created by disable_wechat_ocr.bat

set "SCRIPT_DIR=%~dp0"
if "%SCRIPT_DIR:~-1%"=="\" set "SCRIPT_DIR=%SCRIPT_DIR:~0,-1%"
set "LOG_DIR=%SCRIPT_DIR%\log"
if not exist "%LOG_DIR%" md "%LOG_DIR%" >nul 2>&1
set "LOG_FILE=%LOG_DIR%\WeChatOcrRestore.txt"
if exist "%LOG_FILE%" for %%F in ("%LOG_FILE%") do if %%~zF GTR 1048576 del /f /q "%LOG_FILE%" >nul 2>&1

set "OCR_DIR=%APPDATA%\Tencent\xwechat\XPlugin\Plugins\WeChatOcr"
call :log "restore start : %OCR_DIR%"

if not exist "%OCR_DIR%" (
    call :log "the folder does not exist, nothing to do"
    goto :ok
)

attrib -r -s -h "%OCR_DIR%" /s /d >nul 2>&1
takeown /f "%OCR_DIR%" /r /d y >nul 2>&1
icacls "%OCR_DIR%" /reset /t /c /q >nul 2>&1
icacls "%OCR_DIR%" /remove:d "*S-1-1-0" "*S-1-5-32-544" "*S-1-5-18" "*S-1-5-32-545" /t /c /q >nul 2>&1
icacls "%OCR_DIR%" /grant "*S-1-1-0:(OI)(CI)F" /t /c /q >nul 2>&1
rd /s /q "%OCR_DIR%" >nul 2>&1

if exist "%OCR_DIR%" (
    call :log "error : failed to remove the folder"
    goto :fail
)
call :log "the folder is removed"

:ok
call :log "restore end (ok)"
endlocal
exit /b 0

:fail
call :log "restore end (failed)"
endlocal
exit /b 1

:log
set "LOGLINE=[%DATE% %TIME%] %~1"
>>"%LOG_FILE%" echo !LOGLINE!
exit /b 0
)BAT";

// 通过隐藏窗口的 VBS 启动批处理；任务计划程序只启动 GUI 子系统的 wscript.exe
const char kHiddenLauncher[] = R"VBS(Option Explicit
If WScript.Arguments.Count <> 1 Then WScript.Quit 2

Dim scriptPath, fileSystem, shell, command, exitCode
scriptPath = WScript.Arguments(0)
Set fileSystem = CreateObject("Scripting.FileSystemObject")
If Not fileSystem.FileExists(scriptPath) Then WScript.Quit 2

Set shell = CreateObject("WScript.Shell")
command = "cmd.exe /D /S /C " & Chr(34) & Chr(34) & scriptPath & Chr(34) & Chr(34)
exitCode = shell.Run(command, 0, True)
WScript.Quit exitCode
)VBS";

QString scriptDirPath()
{
    return QDir::toNativeSeparators(
        QDir(QCoreApplication::applicationDirPath()).filePath(QString::fromLatin1(kScriptSubDir)));
}

QString disableScriptPath()
{
    return QDir(scriptDirPath()).filePath(QString::fromLatin1(kDisableScriptName));
}

QString restoreScriptPath()
{
    return QDir(scriptDirPath()).filePath(QString::fromLatin1(kRestoreScriptName));
}

QString hiddenLauncherPath()
{
    return QDir(scriptDirPath()).filePath(QString::fromLatin1(kHiddenLauncherName));
}

QString taskName()
{
    return QString::fromLatin1(kTaskName);
}

QString taskLauncherMarkerPath()
{
    return QDir(scriptDirPath()).filePath(QString::fromLatin1(kTaskLauncherMarkerName));
}

QString taskLauncherFingerprint()
{
    return QStringLiteral("%1\r\n%2\r\n%3\r\n")
        .arg(QString::fromLatin1(kTaskLauncherVersion),
             QDir::toNativeSeparators(hiddenLauncherPath()),
             QDir::toNativeSeparators(disableScriptPath()));
}

// 批处理文件使用 CRLF 换行
QByteArray scriptBytes(const char *text)
{
    QByteArray data(text);
    data.replace("\r\n", "\n");
    data.replace("\n", "\r\n");
    return data;
}

// 按 Windows 命令行解析规则转义参数
QString quoteArgument(const QString &argument)
{
    QString result(1, QLatin1Char('"'));
    int backslashes = 0;
    for (const QChar &ch : argument) {
        if (ch == QLatin1Char('\\')) {
            ++backslashes;
        } else if (ch == QLatin1Char('"')) {
            result += QString(backslashes * 2 + 1, QLatin1Char('\\'));
            result += QLatin1Char('"');
            backslashes = 0;
        } else {
            result += QString(backslashes, QLatin1Char('\\'));
            backslashes = 0;
            result += ch;
        }
    }
    result += QString(backslashes * 2, QLatin1Char('\\'));
    result += QLatin1Char('"');
    return result;
}

bool taskLauncherMarkerMatches()
{
    QFile marker(taskLauncherMarkerPath());
    if (!marker.open(QIODevice::ReadOnly))
        return false;
    return marker.readAll() == taskLauncherFingerprint().toUtf8();
}

bool writeTaskLauncherMarker()
{
    QFile marker(taskLauncherMarkerPath());
    if (!marker.open(QIODevice::WriteOnly | QIODevice::Truncate))
        return false;
    const QByteArray data = taskLauncherFingerprint().toUtf8();
    return marker.write(data) == data.size();
}

// 获取系统目录下的可执行文件（如 schtasks.exe），避免依赖 PATH
QString systemExecutable(const QString &fileName)
{
    wchar_t buffer[MAX_PATH] = {};
    const UINT length = GetSystemDirectoryW(buffer, MAX_PATH);
    if (length == 0 || length >= MAX_PATH)
        return fileName;
    return QDir(QString::fromWCharArray(buffer, static_cast<int>(length))).filePath(fileName);
}

QString taskLauncherCommand()
{
    return quoteArgument(systemExecutable(QStringLiteral("wscript.exe")))
           + QStringLiteral(" //B //NoLogo ")
           + quoteArgument(QDir::toNativeSeparators(hiddenLauncherPath()))
           + QLatin1Char(' ')
           + quoteArgument(QDir::toNativeSeparators(disableScriptPath()));
}

} // namespace

WeChatOcrOptimize::WeChatOcrOptimize(QObject *parent)
    : QObject{parent}
{
    writeScripts();
    createLogonTask();
    runDisableScript();
}

void WeChatOcrOptimize::writeScripts()
{
    if (!QDir().mkpath(scriptDirPath())) {
        qWarning() << "WeChatOcrOptimize: 创建脚本目录失败" << scriptDirPath();
        return;
    }
    writeScriptIfMissing(disableScriptPath(), scriptBytes(kDisableScript));
    writeScriptIfMissing(restoreScriptPath(), scriptBytes(kRestoreScript));
    writeScriptIfMissing(hiddenLauncherPath(), scriptBytes(kHiddenLauncher));
}

bool WeChatOcrOptimize::writeScriptIfMissing(const QString &filePath, const QByteArray &data)
{
    if (QFileInfo::exists(filePath)) {
        qInfo() << "WeChatOcrOptimize: 脚本已存在，跳过生成" << filePath;
        return true;
    }

    QFile file(filePath);
    if (!file.open(QIODevice::WriteOnly | QIODevice::Truncate)) {
        qWarning() << "WeChatOcrOptimize: 写入脚本失败" << filePath << file.errorString();
        return false;
    }

    const bool ok = (file.write(data) == data.size());
    file.close();

    if (ok)
        qInfo() << "WeChatOcrOptimize: 已生成脚本" << filePath;
    else
        qWarning() << "WeChatOcrOptimize: 脚本写入不完整" << filePath;
    return ok;
}

bool WeChatOcrOptimize::processRunning(const QString &exeName)
{
    const HANDLE snapshot = CreateToolhelp32Snapshot(TH32CS_SNAPPROCESS, 0);
    if (snapshot == INVALID_HANDLE_VALUE)
        return false;

    bool running = false;
    PROCESSENTRY32W entry;
    memset(&entry, 0, sizeof(entry));
    entry.dwSize = sizeof(entry);

    if (Process32FirstW(snapshot, &entry)) {
        do {
            if (exeName.compare(QString::fromWCharArray(entry.szExeFile), Qt::CaseInsensitive) == 0) {
                running = true;
                break;
            }
        } while (Process32NextW(snapshot, &entry));
    }

    CloseHandle(snapshot);
    return running;
}

bool WeChatOcrOptimize::runDisableScript()
{
    const QString script = disableScriptPath();
    if (!QFileInfo::exists(script)) {
        qWarning() << "WeChatOcrOptimize: 禁用脚本不存在" << script;
        return false;
    }
    if (processRunning(QStringLiteral("Weixin.exe"))) {
        qWarning() << "WeChatOcrOptimize: 微信正在运行，请退出微信后再执行禁用";
        return false;
    }

    const QPointer<WeChatOcrOptimize> guard(this);
    QThreadPool::globalInstance()->start([guard, script]() {
        int code = runScript(script, false);
        if (code != 0) // 普通权限受限时再尝试管理员权限
            code = runScript(script, true);
        const bool success = (code == 0);
        postToMainThread(guard, [success](WeChatOcrOptimize *self) {
            emit self->actionFinished(QStringLiteral("disable"), success);
        });
    });
    return true;
}

bool WeChatOcrOptimize::removeEmptyOcrFolder()
{
    const QString script = restoreScriptPath();
    if (!QFileInfo::exists(script)) {
        qWarning() << "WeChatOcrOptimize: 取消禁用脚本不存在" << script;
        return false;
    }

    const QPointer<WeChatOcrOptimize> guard(this);
    QThreadPool::globalInstance()->start([guard, script]() {
        int code = runScript(script, false);
        if (code != 0) // 文件夹带拒绝写入 ACL，普通权限失败时再尝试管理员权限
            code = runScript(script, true);
        const bool success = (code == 0);
        postToMainThread(guard, [success](WeChatOcrOptimize *self) {
            emit self->actionFinished(QStringLiteral("restore"), success);
        });
    });
    return true;
}

bool WeChatOcrOptimize::createLogonTask()
{
    const QPointer<WeChatOcrOptimize> guard(this);
    QThreadPool::globalInstance()->start([guard]() {
        bool success = true;
        if (taskExists()) {
            if (taskLauncherMarkerMatches()) {
                qInfo() << "WeChatOcrOptimize: 登录任务计划已使用 VBS 隐藏启动" << taskName();
            } else {
                // 旧版本任务直接执行 .bat，改为经 VBS 隐藏启动并保留原有运行级别
                success = changeTaskAction(false) || changeTaskAction(true);
            }
        } else {
            // 依次尝试：最高权限直接创建 -> 当前权限创建 -> 请求管理员权限创建
            success = createTask(true, false) || createTask(false, false) || createTask(true, true);
        }
        if (success)
            writeTaskLauncherMarker();
        postToMainThread(guard, [success](WeChatOcrOptimize *self) {
            emit self->actionFinished(QStringLiteral("createTask"), success);
        });
    });
    return true;
}

bool WeChatOcrOptimize::removeLogonTask()
{
    const QPointer<WeChatOcrOptimize> guard(this);
    QThreadPool::globalInstance()->start([guard]() {
        bool success = true;
        if (taskExists())
            success = deleteTask(false) || deleteTask(true);
        postToMainThread(guard, [success](WeChatOcrOptimize *self) {
            emit self->actionFinished(QStringLiteral("removeTask"), success);
        });
    });
    return true;
}

bool WeChatOcrOptimize::taskExists()
{
    DWORD exitCode = DWORD(-1);
    const bool started = runProcess(systemExecutable(QStringLiteral("schtasks.exe")),
                                    QStringList{ QStringLiteral("/Query"), QStringLiteral("/TN"),
                                                 taskName() },
                                    QString(), false, &exitCode);
    return started && exitCode == 0;
}

bool WeChatOcrOptimize::createTask(bool highest, bool elevated)
{
    QStringList arguments{ QStringLiteral("/Create"), QStringLiteral("/F"), QStringLiteral("/TN"),
                           taskName(), QStringLiteral("/SC"), QStringLiteral("ONLOGON") };
    if (highest)
        arguments << QStringLiteral("/RL") << QStringLiteral("HIGHEST");

    arguments << QStringLiteral("/TR") << taskLauncherCommand();

    DWORD exitCode = DWORD(-1);
    const bool started = runProcess(systemExecutable(QStringLiteral("schtasks.exe")), arguments,
                                    scriptDirPath(), elevated, &exitCode);
    const bool ok = started && exitCode == 0;
    qInfo() << "WeChatOcrOptimize: 创建登录任务计划" << (ok ? "成功" : "失败")
            << "highest =" << highest << "elevated =" << elevated << "exitCode =" << exitCode;
    return ok;
}

bool WeChatOcrOptimize::changeTaskAction(bool elevated)
{
    const QStringList arguments{ QStringLiteral("/Change"), QStringLiteral("/TN"), taskName(),
                                 QStringLiteral("/TR"), taskLauncherCommand() };
    DWORD exitCode = DWORD(-1);
    const bool started = runProcess(systemExecutable(QStringLiteral("schtasks.exe")), arguments,
                                    scriptDirPath(), elevated, &exitCode);
    const bool ok = started && exitCode == 0;
    qInfo() << "WeChatOcrOptimize: 更新任务为 VBS 隐藏启动" << (ok ? "成功" : "失败")
            << "elevated =" << elevated << "exitCode =" << exitCode;
    return ok;
}

bool WeChatOcrOptimize::deleteTask(bool elevated)
{
    DWORD exitCode = DWORD(-1);
    const bool started = runProcess(systemExecutable(QStringLiteral("schtasks.exe")),
                                    QStringList{ QStringLiteral("/Delete"), QStringLiteral("/F"),
                                                 QStringLiteral("/TN"), taskName() },
                                    QString(), elevated, &exitCode);
    const bool ok = started && exitCode == 0;
    qInfo() << "WeChatOcrOptimize: 删除登录任务计划" << (ok ? "成功" : "失败")
            << "elevated =" << elevated << "exitCode =" << exitCode;
    return ok;
}

int WeChatOcrOptimize::runScript(const QString &scriptPath, bool elevated)
{
    DWORD exitCode = DWORD(-1);
    const QStringList arguments{ QStringLiteral("//B"), QStringLiteral("//NoLogo"),
                                 hiddenLauncherPath(), scriptPath };
    const bool started = runProcess(systemExecutable(QStringLiteral("wscript.exe")), arguments,
                                    QFileInfo(scriptPath).absolutePath(), elevated, &exitCode);
    if (!started) {
        qWarning() << "WeChatOcrOptimize: 启动脚本失败" << scriptPath << "elevated =" << elevated;
        return -1;
    }

    qInfo() << "WeChatOcrOptimize: 脚本执行结束" << scriptPath
            << "elevated =" << elevated << "exitCode =" << exitCode;
    return static_cast<int>(exitCode);
}

bool WeChatOcrOptimize::runProcess(const QString &program, const QStringList &arguments,
                                   const QString &workDir, bool elevated, DWORD *exitCode)
{
    if (exitCode)
        *exitCode = DWORD(-1);

    QString parameterLine;
    for (const QString &argument : arguments) {
        if (!parameterLine.isEmpty())
            parameterLine += QLatin1Char(' ');
        parameterLine += quoteArgument(argument);
    }

    const std::wstring workDirectory = workDir.toStdWString();
    const wchar_t *workDirectoryPtr = workDirectory.empty() ? nullptr : workDirectory.c_str();

    HANDLE process = nullptr;
    if (elevated) {
        // 以管理员身份运行，会弹出 UAC 提示
        const std::wstring fileName = program.toStdWString();
        const std::wstring parameters = parameterLine.toStdWString();

        SHELLEXECUTEINFOW info;
        memset(&info, 0, sizeof(info));
        info.cbSize = sizeof(info);
        info.fMask = SEE_MASK_NOCLOSEPROCESS | SEE_MASK_FLAG_NO_UI;
        info.lpVerb = L"runas";
        info.lpFile = fileName.c_str();
        info.lpParameters = parameters.empty() ? nullptr : parameters.c_str();
        info.lpDirectory = workDirectoryPtr;
        info.nShow = SW_HIDE;

        if (!ShellExecuteExW(&info)) {
            qWarning() << "WeChatOcrOptimize: 以管理员身份启动失败" << program
                       << "error =" << static_cast<int>(GetLastError());
            return false;
        }
        process = info.hProcess;
    } else {
        std::wstring command = quoteArgument(program).toStdWString();
        if (!parameterLine.isEmpty())
            command += L" " + parameterLine.toStdWString();

        STARTUPINFOW startupInfo;
        memset(&startupInfo, 0, sizeof(startupInfo));
        startupInfo.cb = sizeof(startupInfo);
        PROCESS_INFORMATION processInfo;
        memset(&processInfo, 0, sizeof(processInfo));

        if (!CreateProcessW(nullptr, &command[0], nullptr, nullptr, FALSE, CREATE_NO_WINDOW,
                            nullptr, workDirectoryPtr, &startupInfo, &processInfo)) {
            qWarning() << "WeChatOcrOptimize: 启动进程失败" << program
                       << "error =" << static_cast<int>(GetLastError());
            return false;
        }
        CloseHandle(processInfo.hThread);
        process = processInfo.hProcess;
    }

    if (!process)
        return true;

    const DWORD waitResult = WaitForSingleObject(process, kProcessTimeoutMs);
    if (exitCode) {
        DWORD code = DWORD(-1);
        GetExitCodeProcess(process, &code);
        *exitCode = code;
    }
    CloseHandle(process);
    return waitResult == WAIT_OBJECT_0;
}

template <typename Handler>
void WeChatOcrOptimize::postToMainThread(const QPointer<WeChatOcrOptimize> &guard, Handler handler)
{
    QObject *context = QCoreApplication::instance();
    if (!context)
        return;

    // 对象可能已被销毁（如配置关闭时 deleteLater），回到对象线程后再做校验
    QMetaObject::invokeMethod(context, [guard, handler]() {
        if (guard)
            handler(guard.data());
    }, Qt::QueuedConnection);
}
