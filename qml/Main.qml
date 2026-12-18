import QtQuick
import QtQuick.Window
import "Device.js" as Device
import "HackerNews.js" as HN

Window {
    id: app
    visible: true
    width: Device.width; height: Device.height
    color: "white"; title: "HackerNews"
    property string mode: "front"
    property var post: ({})
    property string origin
    property string previous
    property string external
    property bool cleared: false
    property bool confirmClear: false
    property bool browserFailed: false
    Store { id: library }
    Network { id: api }
    Component.onCompleted: {
        library.init()
        // Refresh the restored feed on launch; cached rows stay visible until it arrives.
        front.load(library.section,library.page,true)
        api.ensureStartupConnection()
    }
    function home() {
        reader.stop()
        thread.stop()
        thread.release()
        reader.release()
        mode="front"
        front.load(front.section,front.page,false)
        canvas.forceActiveFocus()
    }
    function open(story,comments) {
        api.cancel()
        post=story
        library.open(post)
        origin=comments || (!post.url && !post.text) ? "discussion" : "reader"
        show(origin)
    }
    function show(screen) {
        reader.stop()
        thread.stop()
        mode=screen
        if (screen==="reader") reader.start(post)
        else if (thread.story.id===post.id && thread.hasPages) thread.resume()
        else thread.start(post)
        canvas.forceActiveFocus()
    }
    function back() {
        if (mode==="front") Qt.quit()
        else if (mode==="link") mode=previous
        else if (mode==="settings" || mode===origin) home()
        else show(origin)
    }
    function follow(url) {
        if (!HN.domain(url)) return
        browserFailed=false
        external=url
        previous=mode
        mode="link"
    }
    function turn(delta) {
        if (mode==="reader") reader.turn(delta)
        else if (mode==="discussion") thread.turn(delta)
        else if (mode==="front") front.turn(delta)
    }
    Item {
        id: canvas
        Rectangle {
            anchors.centerIn: parent; z: 10; width: 560; height: 96
            visible: api.connecting && !connectionDelay.running
            border.width: 3
            Timer {
                id: connectionDelay
                interval: 700
                running: api.connecting
            }
            Label { anchors.centerIn: parent; text: "Connecting to Wi-Fi…"; size: 38 }
        }
        width: 1404; height: app.height/scale; scale: app.width/1404
        transformOrigin: Item.TopLeft; focus: true
        Keys.onPressed: function(event) {
            var key=event.key
            if ([Qt.Key_Back,Qt.Key_Escape].indexOf(key)>=0) app.back()
            else if ([Qt.Key_Right,Qt.Key_PageDown,Qt.Key_Down,Qt.Key_Forward,Qt.Key_Space].indexOf(key)>=0) app.turn(1)
            else if ([Qt.Key_Left,Qt.Key_PageUp,Qt.Key_Up].indexOf(key)>=0) app.turn(-1)
            else { console.log("Unmapped key",key,event.nativeScanCode); return }
            event.accepted=true
        }
        Front {
            id: front; anchors.fill: parent; visible: app.mode==="front"
            store: library; net: api
            onOpenStory: function(story,discussion){app.open(story,discussion)}
            onSettings: { api.cancel(); app.confirmClear=false; app.cleared=false; app.mode="settings" }
        }
        Item {
            visible: app.mode==="reader" || app.mode==="discussion"
            anchors.fill: parent
            Action { x: 26; width: 232; height: 109; label: "‹  Stories"; onTapped: app.home() }
            Action {
                x: 300; width: 207; height: 109; label: library.saved.indexOf(app.post.id)>=0 ? "Unsave" : "Save"
                onTapped: library.toggle(app.post)
            }
            Label {
                x: 515; width: 548; height: 109; horizontalAlignment: Text.AlignHCenter; size: 37; font.bold: true
                text: library.notice || (app.mode==="reader" ? "Article" : "Discussion")
                font.pixelSize: library.notice ? 26 : 37
            }
            Action {
                x: 1065; width: 306; height: 109
                enabled: app.mode==="reader" || !!app.post.url || !!app.post.text
                label: app.mode==="reader" ? "Discussion  ›" : "Article  ›"
                onTapped: app.show(app.mode==="reader" ? "discussion" : "reader")
            }
            Rectangle { x: 54; width: parent.width-108; height: 4; y: 109; color: "black" }
            Reader {
                id: reader; visible: app.mode==="reader"; store: library; net: api
                y: 113; width: parent.width; height: parent.height-y
                onDiscussion: app.show("discussion")
                onLink: function(url){app.follow(url)}
            }
            Discussion {
                id: thread; visible: app.mode==="discussion"; store: library; net: api
                y: 113; width: parent.width; height: parent.height-y
                onLink: function(url){app.follow(url)}
            }
        }
        Column {
            anchors.centerIn: parent; width: parent.width-280; spacing: 54
            visible: app.mode==="settings" || app.mode==="link"
            Label {
                width: parent.width; font.bold: true; size: 60; horizontalAlignment: Text.AlignHCenter
                text: app.mode==="settings" ? "HackerNews" : "Open in browser"
            }
            Label {
                width: parent.width; size: 39; maximumLineCount: 10; horizontalAlignment: Text.AlignHCenter
                text: app.mode==="link" ? app.external : app.cleared ? "Cache cleared." :
                      "Saved stories: "+library.saved.length+" / 30\n\nClearing the cache removes downloaded feeds and unsaved reading material. Your saved stories and read history are kept."
            }
            Action {
                anchors.horizontalCenter: parent.horizontalCenter; width: 440; selected: true
                visible: app.mode==="link" || !app.cleared
                label: app.mode==="link" ? (app.browserFailed ? "Browser unavailable" : "Open original ↗") : app.confirmClear ? "Confirm clear" : "Clear cache"
                onTapped: {
                    if (app.mode==="link") {
                        if (Qt.openUrlExternally(app.external)) app.back()
                        else app.browserFailed=true
                    } else if (app.confirmClear) { library.clearCache(); app.cleared=true }
                    else app.confirmClear=true
                }
            }
            Action { anchors.horizontalCenter: parent.horizontalCenter; width: 300; label: "‹  Back"; onTapped: app.back() }
        }
    }
}
