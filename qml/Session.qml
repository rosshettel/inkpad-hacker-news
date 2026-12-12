import QtQuick
import QtWebEngine
import "Script.js" as Script

Item {
    id: session
    signal finished(var result)
    property string input
    property bool ready: false
    function parse(html,url) {
        input=Script.extract+"("+JSON.stringify(html)+","+JSON.stringify(url)+")"
        deadline.start()
        run()
    }
    function run() {
        if (!input || !ready) return
        view.runJavaScript(input,function(data) {
            if (session && deadline.running) {
                deadline.stop()
                session.finished(data || null)
            }
        })
        input=""
    }
    Timer { id: deadline; interval: 16000; onTriggered: session.finished(null) }
    WebEngineProfile { id: ephemeral; offTheRecord: true; httpCacheType: WebEngineProfile.NoCache }
    WebEngineView {
        id: view
        width: 800; height: 900; visible: false; profile: ephemeral
        settings.autoLoadImages: false
        settings.javascriptCanOpenWindows: false
        settings.localContentCanAccessFileUrls: false
        settings.localContentCanAccessRemoteUrls: false
        settings.focusOnNavigationEnabled: false
        Component.onCompleted: loadHtml("<meta http-equiv=\"Content-Security-Policy\" content=\"default-src 'none'; style-src 'unsafe-inline'\">")
        onLoadingChanged: function(info) {
            if (info.status===WebEngineView.LoadSucceededStatus) {
                session.ready=true
                session.run()
            }
        }
    }
}
