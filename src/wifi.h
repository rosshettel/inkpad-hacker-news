#pragma once
#include <QMap>
#include <QSet>
#include <QTimer>
#include <QUrl>

class Probe;

class Wifi : public QObject {
    Q_OBJECT
public:
    Wifi();
    ~Wifi() override;
    Q_INVOKABLE void prepare(int id, const QUrl &url);
    Q_INVOKABLE void release(int id);
    Q_INVOKABLE void resume();
    Q_INVOKABLE void stop();
signals:
    void checked(int id, bool ready);
private:
    void schedule();
    bool connected();
    QMap<int,QByteArray> waiting;
    QSet<int> active;
    Probe *probe = nullptr;
    QTimer heartbeat;
    bool online = false;
};
