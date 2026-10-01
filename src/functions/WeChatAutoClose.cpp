#include "WeChatAutoClose.h"
#include <qDebug>
#include <QTimer>
#include <windows.h>
#include <tlhelp32.h>
#include "../components/WindowMonitor.h"

WeChatAutoClose::WeChatAutoClose(QObject *parent)
    : QObject{parent}
{
    connect(WindowMonitor::instance(), &WindowMonitor::topWindowChanged, this, [this](){
        QTimer::singleShot(1000, this, [this](){checkToClose();});
    });
    qDebug() << "WeChatAutoClose 已启用";
}

void WeChatAutoClose::checkToClose()
{
    if (!processHasVisibleWindow(L"Weixin.exe")) {
        process.setProcessChannelMode(QProcess::MergedChannels);
        process.start("tasklist", QStringList() << "/FI" << "IMAGENAME eq Weixin.exe");
        connect(&process, &QProcess::finished, this, [this](){
            QString output = QString::fromLocal8Bit(process.readAllStandardOutput());
            if (output.contains("Weixin.exe")) {
                QProcess::startDetached("cmd.exe", QStringList() << "/c" << "taskkill /F /IM Weixin.exe");
                qDebug() << "WeChatAutoClose: 已关闭微信进程";
            }
        });
    }
}

bool WeChatAutoClose::processHasVisibleWindow(const wchar_t *processName)
{
    DWORD targetPid = 0;

    HANDLE snapshot = CreateToolhelp32Snapshot(
        TH32CS_SNAPPROCESS, 0
        );

    if (snapshot == INVALID_HANDLE_VALUE)
        return false;

    PROCESSENTRY32W pe{};
    pe.dwSize = sizeof(pe);

    if (Process32FirstW(snapshot, &pe)) {
        do {
            if (_wcsicmp(pe.szExeFile, processName) == 0) {
                targetPid = pe.th32ProcessID;
                break;
            }
        } while (Process32NextW(snapshot, &pe));
    }

    CloseHandle(snapshot);

    if (targetPid == 0)
        return false;

    struct Context {
        DWORD pid;
        bool found;
    } ctx{ targetPid, false };

    EnumWindows([](HWND hwnd, LPARAM lParam) -> BOOL {
        auto *ctx = reinterpret_cast<Context *>(lParam);

        DWORD pid = 0;
        GetWindowThreadProcessId(hwnd, &pid);

        if (pid != ctx->pid)
            return TRUE;

        if (!IsWindowVisible(hwnd))
            return TRUE;

        // 排除拥有者窗口
        if (GetWindow(hwnd, GW_OWNER) != nullptr)
            return TRUE;

        ctx->found = true;
        return FALSE;

    }, reinterpret_cast<LPARAM>(&ctx));

    return ctx.found;
}
