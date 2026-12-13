// Linux host test: export fake InkView calls to dlsym, use real Qt timers,
// the container's default route and libc hostname resolution.
#include "../src/wifi.h"
#include <QCoreApplication>
#include <QElapsedTimer>
#include <QThread>
#include <atomic>
#include <cassert>

static std::atomic<int> joins, powers, pings;
static std::atomic<bool> up, fail, stale;
extern "C" int QueryNetwork() { return !stale.exchange(false) && up ? 0x200 : 2; }
extern "C" int WiFiPower(int on) {
    assert(on==1 && powers==joins);
    ++powers;
    return 0;
}
extern "C" int NetConnect(const char *name) {
    assert(!name && powers==joins+1);
    ++joins;
    QThread::msleep(100);
    if (fail) return -11;
    up=true;
    return 0;
}
extern "C" int NetMgrPing() { return ++pings; }

template<typename Condition> void until(Condition done, int limit=5000) {
    QElapsedTimer elapsed;
    elapsed.start();
    while (!done()) {
        QCoreApplication::processEvents();
        assert(elapsed.elapsed()<limit);
        QThread::msleep(5);
    }
}

int main(int argc,char **argv) {
    QCoreApplication app(argc,argv);
    Wifi wifi;
    QMap<int,bool> results;
    QObject::connect(&wifi,&Wifi::checked,[&](int id,bool ready) {
        assert(!results.contains(id));
        results[id]=ready;
    });
    QUrl url("https://localhost/");
    if (argc>1 && QByteArray(argv[1])=="missing-symbols") {
        wifi.prepare(1,url);
        until([&]{return results.contains(1);});
        assert(results[1] && joins==0 && powers==0);
        wifi.release(1);
        return 0;
    }
    int transitions=0;
    QObject::connect(&wifi,&Wifi::connectingChanged,[&]{ ++transitions; });
    up=true; // Link inherited from another application.
    for (int id : {10,11}) {
        stale=(id==11);
        wifi.prepare(id,url);
        until([&]{return results.contains(id);});
        assert(results.take(id) && !joins && !powers && !transitions);
        wifi.release(id);
    }
    up=false;
    for (int i=1; i<=4; ++i) wifi.prepare(i,url);
    until([&]{return results.size()==4;});
    assert(joins==1 && results.values().count(true)==4);
    assert(transitions==2 && !wifi.connecting());
    if (argc>1 && QByteArray(argv[1])=="handoff") return 0;
    until([]{return pings>0;},34000);
    assert(pings==1);
    for (int i=1; i<=4; ++i) wifi.release(i);
    up=false; // firmware powers down during idle
    QElapsedTimer idle;
    idle.start();
    until([&]{return idle.elapsed()>32000;},35000);
    assert(pings==1 && joins==1);
    wifi.resume();
    assert(joins==1);
    wifi.prepare(5,url);
    until([&]{return results.contains(5);});
    assert(results[5] && joins==2);
    wifi.stop();
    assert(up);
    up=false;
    wifi.prepare(6,url);
    until([]{return joins==3;});
    wifi.stop(); // suspend mid-join; stale completion must not reach the UI
    wifi.resume();
    wifi.prepare(7,url);
    until([&]{return results.contains(7);});
    assert(results[7] && !results.contains(6) && joins==3);
    wifi.release(7);
    up=false;
    fail=true;
    wifi.prepare(8,url);
    until([&]{return results.contains(8);});
    assert(!results[8] && joins==5);
    wifi.prepare(9,url);
    until([]{return joins==6;});
    wifi.stop();
    QThread::msleep(200);
    QCoreApplication::processEvents();
    assert(!results.contains(9));
}
