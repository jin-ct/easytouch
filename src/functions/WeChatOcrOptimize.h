#ifndef WECHATOCROPTIMIZE_H
#define WECHATOCROPTIMIZE_H

#include <QByteArray>
#include <QObject>
#include <QPointer>
#include <QString>
#include <QStringList>
#include <windows.h>

/**
 * @brief 微信图片查看器 OCR（自动文字识别）禁用助手
 *
 * 构造时在 程序目录/assets/script 下生成禁用 / 取消禁用脚本，并创建“用户登录时执行”
 * 的 Windows 任务计划程序，两者已存在则跳过。
 */
class WeChatOcrOptimize : public QObject
{
    Q_OBJECT
public:
    explicit WeChatOcrOptimize(QObject *parent = nullptr);

    Q_INVOKABLE bool runDisableScript();     // 立即执行禁用脚本
    Q_INVOKABLE bool removeEmptyOcrFolder(); // 删除空白 WeChatOcr 文件夹，即取消禁用
    Q_INVOKABLE bool removeLogonTask();      // 删除登录任务计划
    Q_INVOKABLE bool createLogonTask();      // 创建登录任务计划，已存在则跳过

signals:
    // action: disable / restore / createTask / removeTask
    void actionFinished(const QString &action, bool success);

private:
    void writeScripts();
    static bool writeScriptIfMissing(const QString &filePath, const QByteArray &data);

    static bool processRunning(const QString &exeName);
    static bool taskExists();
    static bool createTask(bool highest, bool elevated);
    static bool changeTaskAction(bool elevated);
    static bool deleteTask(bool elevated);
    static int runScript(const QString &scriptPath, bool elevated);
    static bool runProcess(const QString &program, const QStringList &arguments,
                           const QString &workDir, bool elevated, DWORD *exitCode);

    template <typename Handler>
    static void postToMainThread(const QPointer<WeChatOcrOptimize> &guard, Handler handler);
};

#endif // WECHATOCROPTIMIZE_H
