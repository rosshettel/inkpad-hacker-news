import QtQuick
import "Comments.js" as Comments
import "HackerNews.js" as HN
import "Sample.js" as Sample
import "Device.js" as Device

Item {
    id: reader
    required property var net
    required property var store
    property var story: ({})
    property var article: ({})
    property string message
    property bool loading: false
    signal discussion()
    signal link(string url)
    function start(post) {
        story=post
        message=""
        sheet.pages=[]
        sheet.page=0
        if (!story.url) {
            if (!story.text) { discussion(); return }
            show({blocks:Comments.blocks(story.text),author:story.by})
            return
        }
        var cached=store.readPart("article",null)
        if (cached && cached.url===story.url) { show(cached); return }
        if (Device.demo) { complete(Sample.article(story)); return }
        message="Preparing article…"
        loading=true
        net.fetch(story.url,function(html) {
            if (!html || !/<(html|body|p|article|div|main)\b/i.test(html)) { complete(null); return }
            browser.active=true
            if (browser.item) browser.item.parse(html,story.url)
            else complete(null)
        },true)
    }
    function complete(data) {
        loading=false
        browser.active=false
        if (!data || !data.blocks || !data.blocks.length) {
            message="Couldn’t extract this article. Check Wi-Fi or try the original page."
            return
        }
        data.url=story.url
        store.writePart("article",data)
        show(data)
    }
    function stop() {
        net.cancel()
        loading=false
        browser.active=false
    }
    function release() {
        sheet.pages=[]
        article={}
        story={}
    }
    function show(data) {
        message=""
        article=data
        info.forceLayout()
        compose(store.readPart("offset",0))
        if (!sheet.pages.length) message="There is no readable text in this submission."
    }
    function compose(anchor) { sheet.compose([{blocks:article.blocks}],anchor) }
    function resize(d) {
        var anchor=sheet.offset()
        store.typeSize=Math.max(30,Math.min(65,store.typeSize+d))
        store.sync()
        compose(anchor)
    }
    function turn(d) {
        if (sheet.page+d>=0 && sheet.page+d<sheet.pages.length) {
            sheet.page+=d
            store.writePart("offset",sheet.offset())
        } else if (d>0 && sheet.pages.length) discussion()
    }
    Loader { id: browser; active: false; source: "Session.qml"; visible: false }
    Connections {
        target: browser.item
        function onFinished(result){reader.complete(result)}
    }
    Label {
        x: 90; width: parent.width-640; height: 98; sans: true; font.bold: true; size: 30; maximumLineCount: 1
        text: sheet.page ? reader.story.title || "" : (HN.domain(reader.story.url) || "Hacker News").toUpperCase()
    }
    Action { x: parent.width-535; width: 210; visible: !!reader.story.url; label: "Original ↗"; onTapped: reader.link(reader.story.url) }
    Action { x: parent.width-310; width: 120; size: 34; label: "A−"; enabled: reader.store.typeSize>30 && !reader.message; onTapped: reader.resize(-5) }
    Action { x: parent.width-185; width: 120; size: 42; label: "A+"; enabled: reader.store.typeSize<65 && !reader.message; onTapped: reader.resize(5) }
    Column {
        id: info
        visible: !sheet.page && !reader.message
        x: 90; y: 108; width: parent.width-2*x; spacing: 24
        Label {
            width: parent.width; text: reader.article.title || reader.story.title || ""
            maximumLineCount: 4; size: 65; font.bold: true; font.letterSpacing: -1
        }
        Label {
            width: parent.width; size: 31; sans: true; maximumLineCount: 2
            text: [reader.article.author || "Submitted by "+reader.story.by,reader.article.date].filter(Boolean).join("   ·   ")
        }
    }
    MouseArea {
        y: 100; width: parent.width; height: parent.height-210; enabled: !reader.message
        onClicked: function(mouse){reader.turn(mouse.x<width*0.38 ? -1 : 1)}
    }
    Sheet {
        net: reader.net
        id: sheet; objectName: "articleSheet"; x: 90; y: 108; width: parent.width-2*x; height: parent.height-y-130
        typeSize: reader.store.typeSize; banner: info.implicitHeight+50
        onLink: function(url){reader.link(url)}
    }
    Pager {
        visible: !reader.message; page: sheet.page; pages: sheet.pages.length
        lastAction: page+1===pages
        nextLabel: lastAction ? "Discussion  ›" : "Next  ›"
        onTurn: function(d){reader.turn(d)}
    }
    Column {
        visible: !!reader.message; anchors.centerIn: parent; width: parent.width-280; spacing: 46
        Label { width: parent.width; size: 55; font.bold: true; text: reader.story.title || ""; horizontalAlignment: Text.AlignHCenter }
        Label { width: parent.width; size: 39; text: reader.message; horizontalAlignment: Text.AlignHCenter }
        Row {
            anchors.horizontalCenter: parent.horizontalCenter; spacing: 36
            Action { visible: !reader.loading; width: 220; label: "Retry"; onTapped: reader.start(reader.story) }
            Action { width: 295; label: "Discussion"; selected: true; onTapped: reader.discussion() }
        }
    }
}
