#include <QGuiApplication>
#include <QQmlApplicationEngine>
#include <QQmlContext>
#include "wifi.h"
#include <QQuickWindow>
#include <cstdio>
#include <cstdlib>
#include <unistd.h>
#include <dlfcn.h>
#include <fcntl.h>
#include <inkview.h>

// The cross-build image omits WebEngine. Use the firmware's Qt 6.8 module.
// Failure leaves the front page usable and the Session loader reports an error.
static void initializeWebEngine() {
    void *lib=dlopen("libQt6WebEngineQuick.so.6", RTLD_NOW | RTLD_GLOBAL);
    if (!lib) return;
    auto init=reinterpret_cast<void(*)()>(dlsym(lib, "_ZN16QtWebEngineQuick10initializeEv"));
    if (init) init();
}

static const char *directory = "/mnt/ext1/system/inkpad-hn";

int main(int argc, char **argv) {
    if (chdir(directory)) return 1;
    int log=::open("startup.log", O_CREAT|O_WRONLY|O_TRUNC, 0600);
    if (log>=0) { dup2(log,2); close(log); }
    setenv("QT_QPA_PLATFORM","pocketbook2",1);
    setenv("QT_PLUGIN_PATH","/ebrmain/plugins",1);
    setenv("QT_QUICK_BACKEND","software",1);
    setenv("QTWEBENGINEPROCESS_PATH",access("/ebrmain/libexec/QtWebEngineProcess",X_OK)==0
        ? "/ebrmain/libexec/QtWebEngineProcess" : "/ebrmain/cramfs/libexec/QtWebEngineProcess",1);
    setenv("QTWEBENGINE_RESOURCES_PATH","/ebrmain/resources",1);
    setenv("QTWEBENGINE_LOCALES_PATH","/ebrmain/translations/qtwebengine_locales",1);
    setenv("QTWEBENGINE_CHROMIUM_FLAGS","--disable-gpu",1);
    QCoreApplication::setSetuidAllowed(true);
    InitInkview(TASK_MAKEACTIVE);
    FILE *device=std::fopen("Device.js","w");
    if (!device) return 2;
    std::fprintf(device,"var width=%d, height=%d, demo=false\n", ScreenWidth(),ScreenHeight()-PanelHeight());
    std::fclose(device);
    QQuickWindow::setGraphicsApi(QSGRendererInterface::Software);
    initializeWebEngine();
    QGuiApplication app(argc,argv);
#ifndef MINIMAL_LAUNCHER
    Wifi wifi;
    QObject::connect(&app,&QCoreApplication::aboutToQuit,&wifi,&Wifi::stop);
#endif
    QQmlApplicationEngine engine;
#ifndef MINIMAL_LAUNCHER
    engine.rootContext()->setContextProperty("nativeWifi",&wifi);
#endif
    engine.addImportPath(QStringLiteral("/ebrmain/qml"));
    engine.load(QStringLiteral("/mnt/ext1/system/inkpad-hn/Main.qml"));
    if (engine.rootObjects().isEmpty()) return 3;
    return app.exec();
}
