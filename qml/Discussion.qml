import QtQuick
import "Comments.js" as Comments
import "HackerNews.js" as HN

Item {
    id: thread
    required property var net
    required property var store
    property var story: ({kids:[]})
    property var items: ({})
    property var folded: ({})
    property var need: []
    property int root: 0
    property bool skipPost: false
    property var history: []
    property bool loading: false
    property bool failed: false
    readonly property bool hasPages: !!sheet.pages.length
    property int firstRoot: sheet.lines.length ? sheet.lines[0].group.top : root
    signal link(string url)
    function release() {
        sheet.pages=[]
        items={}
        history=[]
        story={kids:[]}
    }
    function resume() {
        layout(sheet.offset())
        if (need.length && sheet.pages.length<=1) fetch(false)
    }
    function start(post) {
        story=post
        items=store.readPart("comments",{})
        var mark=store.readPart("thread",{})
        folded=mark.folded || {}
        history=[]
        root=mark.root<story.kids.length ? mark.root : 0
        skipPost=!!mark.skipPost && !!story.kids.length
        layout(mark.offset || 0)
        if (need.length && sheet.pages.length<=1) fetch(false)
    }
    function remember() {
        store.writePart("thread",{root:root,offset:sheet.offset(),folded:folded,skipPost:skipPost})
    }
    function layout(offset) {
        var tree=Comments.flatten(story,items,folded,root,skipPost)
        need=tree.need
        failed=false
        tree.rows.forEach(function(row){
            row.folded=!!folded[row.node.id]
            row.blocks=row.folded ? [] : Comments.blocks(row.node.text || "[no text]")
        })
        sheet.compose(tree.rows,offset)
    }
    function fetch(advance,budget) {
        if (loading || !need.length) return
        var initial=budget===undefined
        if (initial) budget=6
        loading=true
        failed=false
        var target=need[0],before=sheet.page,anchor=sheet.offset(),prior=sheet.lines.length
        // Once the initial siblings are cached, follow only the unknown
        // branch. Don't spend another full batch on each level of nesting.
        net.items(initial ? need : [target],true,function(result) {
            loading=false
            for (var id in result) if (result[id]) items[id]=result[id]
            layout(anchor)
            failed=!items[target]
            var next=advance && sheet.lines.length===prior
            if (!failed && need.length && budget>1 && sheet.pages.length<=before+(next ? 2 : 1)) {
                fetch(next,budget-1)
                return
            }
            store.writePart("comments",items)
            if (next && before+1<sheet.pages.length) sheet.page=before+1
            remember()
        })
    }
    function stop() {
        net.cancel()
        if (loading) store.writePart("comments",items)
        loading=false
    }
    function find(id) {
        for (var p=0;p<sheet.pages.length;p++) {
            if (sheet.pages[p].lines.some(function(l){return l.group.node.id===id})) {
                sheet.page=p
                return true
            }
        }
        return false
    }
    function jump(index) {
        if (index>=story.kids.length) return
        stop()
        history=history.concat([{root:root,offset:sheet.offset(),skipPost:skipPost}])
        root=index
        skipPost=true
        layout(0)
        if (sheet.pages.length<=1 && need.length) fetch(false)
        remember()
    }
    function turn(d) {
        if (loading) return
        if (sheet.page+d>=0 && sheet.page+d<sheet.pages.length) sheet.page+=d
        else if (d>0 && need.length) { fetch(true); return }
        else if (d<0 && (root || history.length || skipPost)) {
            var mark=history[history.length-1] || {root:Math.max(0,root-1),offset:0}
            history=history.slice(0,-1)
            root=mark.root
            skipPost=!!mark.skipPost
            layout(mark.offset)
            if (!sheet.pages.length && need.length) fetch(false)
        }
        remember()
    }
    Label {
        x: 72; y: 12; width: parent.width-144; height: 102
        text: thread.story.title || ""; size: 40; font.bold: true; maximumLineCount: 2
    }
    Label {
        x: 72; y: 114; width: 790; height: 70; size: 29; sans: true
        maximumLineCount: 1
        text: thread.story.score+" points  ·  "+HN.count(thread.story.descendants)+"  ·  "+thread.story.by
    }
    Action {
        x: parent.width-466; y: 110; width: 411; height: 78
        label: "Next top-level  ›"
        enabled: thread.firstRoot+1<thread.story.kids.length
        onTapped: thread.jump(thread.firstRoot+1)
    }
    MouseArea {
        x: 0; y: 194; width: parent.width; height: parent.height-y-110
        onClicked: function(mouse){thread.turn(mouse.x<width*0.38 ? -1 : 1)}
    }
    Sheet {
        net: thread.net
        id: sheet; objectName: "commentSheet"; x: 72; y: 198; width: parent.width-2*x; height: parent.height-y-126
        compact: true; typeSize: thread.store.typeSize-5; author: thread.story.by || ""
        onLink: function(url){thread.link(url)}
        onFold: function(group) {
            thread.stop()
            var id=group.node.id
            if (thread.folded[id]) delete thread.folded[id]
            else thread.folded[id]=true
            thread.layout(offset())
            thread.find(id)
            thread.remember()
        }
        onGoParent: function(group){thread.find(group.parent); thread.remember()}
    }
    Column {
        visible: !sheet.pages.length; anchors.centerIn: parent; width: parent.width-200; spacing: 38
        Label {
            width: parent.width; size: 44; horizontalAlignment: Text.AlignHCenter
            text: thread.loading ? "Loading discussion…" : thread.failed ? "Comments unavailable. Check Wi-Fi." : "No comments yet."
        }
        Action {
            visible: thread.failed; label: "Retry"; selected: true
            width: 300; anchors.horizontalCenter: parent.horizontalCenter
            onTapped: thread.fetch(false)
        }
    }
    Pager {
        page: sheet.page; pages: sheet.pages.length; more: !!thread.need.length
        previous: page>0 || thread.root>0 || !!thread.history.length || thread.skipPost
        nextLabel: thread.failed ? "Retry" : page+1>=pages && more ? "Load more  ›" : "Next  ›"
        note: thread.loading ? "Loading…" : thread.failed ? "Offline · Retry or skip to next thread" :
              thread.firstRoot<0 ? "Submission" : pages ? "Thread "+(thread.firstRoot+1)+" of "+thread.story.kids.length : ""
        onTurn: function(d){thread.turn(d)}
    }
}
