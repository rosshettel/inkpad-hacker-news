#pragma once
#include <QMap>
#include <QSet>
#include <QTimer>
#include <QUrl>

class Probe;

class Wifi : public QObject {
    Q_OBJECT
    Q_PROPERTY(bool connecting READ connecting NOTIFY connectingChanged)
public:
    Wifi();
    ~Wifi() override;
    bool connecting() const { return joining; }
    Q_INVOKABLE void prepare(int id, const QUrl &url);
    Q_INVOKABLE void release(int id);
    Q_INVOKABLE void resume();
    Q_INVOKABLE void stop();
signals:
    void connectingChanged();
    void checked(int id, bool ready);
private:
    void setConnecting(bool value);
    void cancelProbe();
    void schedule();
    bool connected();
    QMap<int,QByteArray> waiting;
    QSet<int> active;
    Probe *probe = nullptr;
    QTimer heartbeat;
    bool online = false;
    bool joining = false;
};
