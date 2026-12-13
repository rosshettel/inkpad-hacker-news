#include "wifi.h"
#include <QDebug>
#include <QFile>
#include <QThread>
#include <dlfcn.h>
#include <netdb.h>
#include <inkview.h>

namespace {
template<typename T> T resolve(const char *name) {
    return reinterpret_cast<T>(dlsym(RTLD_DEFAULT,name));
}

// SDK 6.3.0 signatures. Older headers can omit NetMgrPing entirely.
const auto query = resolve<int(*)()>("QueryNetwork");
const auto power = resolve<int(*)(int)>("WiFiPower");
const auto join = resolve<int(*)(const char*)>("NetConnect");
const auto ping = resolve<int(*)()>("NetMgrPing");

bool defaultRoute(bool requireWifiCarrier=false) {
    QFile routes("/proc/net/route");
    if (!routes.open(QIODevice::ReadOnly)) return false;
    // procfs reports size zero even when there are routes.
    for (const auto &line : routes.readAll().split('\n')) {
        auto fields = line.simplified().split(' ');
        if (fields.size() < 8 || fields[1] != "00000000" || fields[7] != "00000000"
            || (fields[3].toUInt(nullptr,16) & 0x201) != 1) continue; // UP, !REJECT
        if (!requireWifiCarrier) return true;
        const auto &iface = fields[0];
        if (!iface.startsWith("wlan") && !iface.startsWith("mlan")
            && !QFile::exists("/sys/class/net/"+iface+"/wireless")) continue;
        QFile carrier("/sys/class/net/"+iface+"/carrier");
        if (carrier.open(QIODevice::ReadOnly) && carrier.readAll().trimmed()=="1") return true;
    }
    return false;
}

bool linkUp() {
    if (!query) return true; // Fall back to the kernel route and DNS checks.
    int state = query();
    if (state >= 0 && (state & NET_CONNECTED)) return true;
    // The firmware reads a shared connection flag, not the wireless carrier.
    // Don't restart a live, routed Wi-Fi interface during app handoff.
    return defaultRoute(true);
}
}

// Only one worker at a time, including after cancellation. Neither NetConnect
// nor libc DNS is interruptible. The worker owns its input and never touches
// the engine or the manager, so shutdown need not wait for either call.
class Probe : public QThread {
    Q_OBJECT
signals:
    void joining(bool value);
public:
    explicit Probe(QByteArray name) : host(name) {}
    const QByteArray host;
    bool ready = false;
    bool joined = false;
    bool cancelled = false; // UI thread only; Qt resets interruption on exit.

    void cancel() {
        cancelled = true;
        requestInterruption();
    }

    void run() override {
        if (host.isEmpty() || isInterruptionRequested()) return;
        // InkView can briefly report no link during an application handoff.
        // Give the existing connection a chance to appear before powering on.
        if (!linkUp()) {
            msleep(350);
            if (linkUp()) qInfo() << "wifi: reusing link after app switch";
        }
        for (int attempt=0; attempt<2 && !isInterruptionRequested(); ++attempt) {
            if (!linkUp()) {
                if (!power || !join) {
                    qWarning() << "wifi: missing WiFiPower or NetConnect";
                    return;
                }
                fprintf(stderr,"wifi: disconnected, connecting (attempt %d)\n",attempt+1);
                emit joining(true);
                int rc = power(1);
                if (isInterruptionRequested()) return;
                int result = join(nullptr);
                emit joining(false);
                qInfo() << "wifi: WiFiPower" << rc << "NetConnect" << result;
                if (result == NET_ABORTED) return;
                if (result != NET_OK) {
                    msleep(750);
                    continue;
                }
                joined = true;
            }
            for (int i=0; i<24 && !isInterruptionRequested(); ++i) {
                if (linkUp() && defaultRoute()) {
                    // Reload resolv.conf after DHCP (older glibc can retain
                    // the offline configuration). Resolve the actual target.
                    auto reload = resolve<int(*)()>("res_init");
                    if (!reload) reload = resolve<int(*)()>("__res_init");
                    if (reload) reload();
                    addrinfo hints{}, *addresses = nullptr;
                    hints.ai_socktype = SOCK_STREAM;
                    int error = getaddrinfo(host.constData(),nullptr,&hints,&addresses);
                    if (!error) {
                        freeaddrinfo(addresses);
                        ready = linkUp() && defaultRoute();
                        if (ready) return;
                    } else {
                        qWarning() << "wifi: DNS failed" << host << gai_strerror(error);
                    }
                    break;
                }
                msleep(250);
            }
            if (!isInterruptionRequested()) {
                qWarning() << "wifi: link, route or DNS not ready" << host;
                msleep(750);
            }
        }
    }
};

Wifi::Wifi() {
    if (!query) qWarning() << "wifi: QueryNetwork unavailable, using route and DNS";
    if (!ping) qWarning() << "wifi: NetMgrPing unavailable";
    heartbeat.setInterval(30000);
    connect(&heartbeat,&QTimer::timeout,this,[this] {
        if (!connected()) {
            heartbeat.stop();
            return;
        }
        int result = ping();
        qInfo() << "wifi: NetMgrPing" << result;
    });
}

Wifi::~Wifi() { stop(); }

void Wifi::setConnecting(bool value) {
    if (joining == value) return;
    joining = value;
    emit connectingChanged();
}

void Wifi::cancelProbe() {
    if (probe) probe->cancel();
    setConnecting(false);
}

bool Wifi::connected() {
    bool up = linkUp();
    if (online && !up) qWarning() << "wifi: disconnected";
    online = up;
    return up;
}

void Wifi::resume() {
    bool up = connected();
    qInfo() << "wifi: resume, connected" << up;
}

void Wifi::prepare(int id, const QUrl &url) {
    waiting.insert(id,QUrl::toAce(url.host()));
    schedule();
}

void Wifi::schedule() {
    if (probe || waiting.isEmpty()) return;
    auto *job = new Probe(waiting.first());
    probe = job;
    connect(job,&Probe::joining,this,[this,job](bool value) {
        if (!job->cancelled) setConnecting(value);
    });
    connect(job,&QThread::finished,this,[this,job] {
        probe = nullptr;
        setConnecting(false);
        if (!job->cancelled) {
            const auto ids = waiting.keys(job->host);
            if (job->ready && job->joined) qInfo() << "wifi: reconnected";
            for (int id : ids) {
                if (!waiting.remove(id)) continue;
                bool ready = job->ready && connected();
                if (ready) {
                    active.insert(id);
                    if (ping && query && !heartbeat.isActive()) heartbeat.start();
                }
                emit checked(id,ready);
            }
        }
        schedule();
    });
    connect(job,&QThread::finished,job,&QObject::deleteLater);
    job->start();
}

void Wifi::release(int id) {
    waiting.remove(id);
    active.remove(id);
    if (probe && !waiting.values().contains(probe->host)) cancelProbe();
    if (active.isEmpty() && waiting.isEmpty()) heartbeat.stop();
}

void Wifi::stop() {
    heartbeat.stop();
    waiting.clear();
    active.clear();
    cancelProbe();
}

#include "wifi.moc"
