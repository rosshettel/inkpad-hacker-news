import QtQuick
import "HackerNews.js" as HN

Item {
    id: front
    required property var store
    required property var net
    property int section: 0
    property int page: 0
    property var ranking: []
    property var rows: []
    property string status
    property double updated
    property bool loading: false
    readonly property bool saved: section===6
    readonly property int pages: Math.ceil(ranking.length/HN.batch)
    signal openStory(var story,bool discussion)
    signal settings()
    function turn(d) {
        if (page+d>=0 && page+d<pages) load(section,page+d,false)
    }
    function load(index,p,refresh) {
        net.cancel()
        preload.stop()
        section=index
        var feed=store.get("feed"+index,{})
        ranking=saved ? store.saved : feed.ids || []
        updated=feed.time || 0
        page=Math.min(p,Math.max(0,pages-1))
        status=""
        loading=false
        store.section=index
        store.page=page
        if (saved || !ranking.length || refresh) showRows()
        if (saved) { status=pages ? "Saved on this device" : "No saved stories yet."; return }
        if (!ranking.length || refresh) {
            loading=true
            status="Updating…"
            net.fetch(HN.endpoint(index),function(data) {
                var ids=HN.ids(data)
                if (!ids.length) {
                    loading=false
                    status=rows.length ? "Offline · Showing cached stories" : "Couldn’t reach Hacker News. Check Wi-Fi."
                    return
                }
                updated=Date.now()
                ranking=ids
                store.put("feed"+index,{ids:ids,time:updated})
                page=0
                store.page=0
                fill(true)
            })
        } else fill(false)
    }
    function subset(p) { return ranking.slice(p*HN.batch,(p+1)*HN.batch) }
    function showRows() {
        rows=subset(page).map(function(id){return store.story(id)})
    }
    function fill(force) {
        showRows()
        var missing=subset(page).filter(function(id){return force || !store.story(id)})
        loading=!!missing.length
        status=loading ? "Loading stories…" : ""
        net.items(missing,false,function(items) {
            if (missing.length) store.add(items)
            showRows()
            loading=false
            status=missing.some(function(id){return !items[id]}) ? "Some stories unavailable · Tap Refresh" : ""
            if (!status && missing.length && page+1<pages) preload.restart()
        })
    }
    Timer {
        id: preload; interval: 1800
        onTriggered: {
            if (!front.visible) return
            var next=front.subset(front.page+1).filter(function(id){return !front.store.story(id)})
            if (next.length) front.net.items(next.slice(0,3),false,function(items){front.store.add(items)})
        }
    }
    Rectangle {
        x: 58; y: 44; width: 92; height: 92; color: "#ff6600"
        Label { anchors.fill: parent; horizontalAlignment: Text.AlignHCenter; text: "Y"; color: "white"; size: 74; sans: true }
    }
    Label {
        x: 180; height: 180; width: 655; size: 85; font.bold: true; font.letterSpacing: -3
        text: "Hacker News"
    }
    Action { x: 865; y: 44; width: 183; label: "Refresh"; visible: !front.saved; onTapped: front.load(front.section,0,true) }
    Action { x: 1050; y: 44; width: 190; label: "Settings"; onTapped: front.settings() }
    Action { x: 1240; y: 44; width: 125; label: "Exit"; onTapped: Qt.quit() }
    Rectangle { x: 56; y: 172; height: 5; width: parent.width-112; color: "black" }
    Row {
        x: 56; y: 183
        Repeater {
            model: HN.feeds
            Action {
                width: (front.width-112)/HN.feeds.length; height: 88
                label: modelData; selected: front.section===index; size: 35
                onTapped: front.load(index,0,false)
            }
        }
    }
    Rectangle { x: 56; y: 277; height: 3; width: parent.width-112; color: "black" }
    Column {
        x: 56; y: 280; width: parent.width-112
        Repeater {
            model: front.rows
            Item {
                id: row
                property var story: modelData || ({})
                property int rank: front.page*HN.batch+index+1
                property bool read: front.store.readIds.indexOf(story.id)>=0
                width: parent.width; height: (front.height-390)/HN.batch
                Rectangle { visible: index>0; width: parent.width; height: 2; color: "#aaa" }
                Label {
                    width: 88; height: parent.height; text: row.rank; sans: true; size: row.rank>99 ? 36 : 43
                    color: row.read ? "#777" : "#333"; font.bold: !row.read
                }
                Column {
                    x: 104; width: parent.width-409; anchors.verticalCenter: parent.verticalCenter; spacing: 8
                    Label {
                        width: parent.width; size: 42; font.bold: !row.read; maximumLineCount: 2
                        text: row.story.title || (front.loading ? "…" : "Story unavailable")
                    }
                    Label {
                        visible: !!row.story.title; width: parent.width; size: 29; sans: true; color: "#454545"; maximumLineCount: 1
                        text: (row.read ? "Read  ·  " : "")+(HN.domain(row.story.url) || "news.ycombinator.com")+
                              "  ·  "+row.story.score+" points  ·  "+HN.age(row.story.time)+"  ·  "+row.story.by
                    }
                }
                MouseArea {
                    anchors.fill: parent; enabled: !!row.story.id
                    onClicked: front.openStory(row.story,false)
                }
                Rectangle { x: parent.width-275; y: 44; width: 2; height: parent.height-88; color: "#aaa" }
                Action {
                    visible: !!row.story.title; x: parent.width-271; width: 271; y: 16; height: parent.height-32
                    label: HN.count(row.story.descendants)+"  ›"; size: 29
                    onTapped: front.openStory(row.story,true)
                }
            }
        }
    }
    Column {
        visible: !front.rows.length; width: parent.width-180; anchors.centerIn: parent; spacing: 40
        Label { width: parent.width; size: 46; text: front.status; horizontalAlignment: Text.AlignHCenter }
        Action {
            visible: !front.loading && !front.saved; width: 280; anchors.horizontalCenter: parent.horizontalCenter
            selected: true; label: "Retry"; onTapped: front.load(front.section,0,true)
        }
    }
    Pager {
        page: front.page; pages: front.pages; onTurn: function(d){front.turn(d)}
        note: !front.rows.length ? "" : front.status || "Updated "+Qt.formatDateTime(new Date(front.updated),"MMM d, h:mm AP")
    }
}
