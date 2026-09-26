#ifndef WECHATAUTOCLOSE_H
#define WECHATAUTOCLOSE_H

#include <QObject>

class WeChatAutoClose : public QObject
{
    Q_OBJECT
public:
    explicit WeChatAutoClose(QObject *parent = nullptr);

signals:
};

#endif // WECHATAUTOCLOSE_H
