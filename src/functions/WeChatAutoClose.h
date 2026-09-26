#ifndef WECHATAUTOCLOSE_H
#define WECHATAUTOCLOSE_H

#include <QObject>
#include <QProcess>

class WeChatAutoClose : public QObject
{
    Q_OBJECT
public:
    explicit WeChatAutoClose(QObject *parent = nullptr);

    void checkToClose();

signals:

private:
    bool processHasVisibleWindow(const wchar_t *processName);
    QProcess process;
};

#endif // WECHATAUTOCLOSE_H
