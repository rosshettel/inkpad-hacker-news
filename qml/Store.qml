import QtQuick
import QtCore
import "Cache.js" as Cache
import "HackerNews.js" as HN

Item {
    id: store
    readonly property string base: Qt.resolvedUrl(".").toString()
    property alias section: prefs.section
    property alias page: prefs.page
    property alias typeSize: prefs.typeSize
    property var saved: []
    property var readIds: []
    property var slots: []
    property var stories: ({})
    property var pinned: ({})
    property int current: 0
    property string notice
    Settings {
        id: prefs
        location: store.base+"library.ini"
        property int typeSize: 40
        property int storiesPerPage: 7
        property int section: 0
        property int page: 0
    }
    Settings { id: disk; location: store.base+"slot-0.ini" }
    // Keep frequently written page anchors separate from the article bodies.
    Settings { id: marks; location: store.base+"positions.ini" }
    property int slotNumber: 0
    function sync() { prefs.sync() }
    function get(key,fallback) {
        try { return JSON.parse(prefs.value(key,"")) || fallback } catch(e){return fallback}
    }
    function put(key,data) { prefs.setValue(key,JSON.stringify(data)) }
    function init() {
        if (prefs.storiesPerPage!==HN.batch) {
            // Keep the old top-ranked story on the restored page after an update.
            prefs.page=Math.floor(prefs.page*prefs.storiesPerPage/HN.batch)
            if (prefs.storiesPerPage===7 && prefs.typeSize===45) prefs.typeSize=40
            prefs.storiesPerPage=HN.batch
        }
        slots=get("slots",[])
        pinned=get("pinned",{})
        saved=get("saved",[])
        stories=get("stories",{})
        readIds=get("read",[])
    }
    function story(id) { return stories[id] || pinned[id] || null }
    function add(items) {
        var order=get("order",[])
        for (var id in items) {
            if (!items[id]) continue
            stories[id]=items[id]
            order=Cache.recent(order,id,126)
        }
        for (var key in stories) if (order.indexOf(key)<0) delete stories[key]
        put("order",order)
        put("stories",stories)
        sync()
    }
    function select(slot) {
        slotNumber=slot
        disk.location=base+"slot-"+slot+".ini"
    }
    function open(post) {
        notice=""
        current=post.id
        readIds=Cache.recent(readIds,current,1500)
        put("read",readIds)
        slots=Cache.allocate(slots,current,saved,42)
        select(slots[0].slot)
        if (Number(disk.value("id",0))!==current) {
            erase()
            disk.setValue("id",current)
            disk.sync()
        }
        put("slots",slots)
        sync()
    }
    function erase() {
        ;["comments","article","id"].forEach(function(key){disk.setValue(key,"")})
        marks.setValue("offset"+slotNumber,"")
        marks.setValue("thread"+slotNumber,"")
        marks.sync()
        disk.sync()
    }
    function toggle(post) {
        notice=""
        if (saved.indexOf(post.id)>=0) {
            delete pinned[post.id]
            saved=saved.filter(function(id){return id!==post.id})
        } else {
            if (saved.length>=30) { notice="Library full. Remove a saved story first."; return }
            pinned[post.id]=post
            saved=[post.id].concat(saved)
        }
        put("pinned",pinned)
        put("saved",saved)
        sync()
    }
    function readPart(key,fallback) {
        try {
            var raw=key==="thread" || key==="offset" ? marks.value(key+slotNumber,"") : disk.value(key,"")
            return JSON.parse(raw) || fallback
        } catch(e){return fallback}
    }
    function writePart(key,obj) {
        var data=JSON.stringify(obj)
        if (data.length>480000) { notice="Cache limit reached. New content is session only."; return }
        if (key==="thread" || key==="offset") {
            marks.setValue(key+slotNumber,data)
            marks.sync()
            return
        }
        disk.setValue(key,data)
        disk.sync()
    }
    function clearCache() {
        stories={}
        put("stories",{})
        put("order",[])
        for (var i=0;i<6;i++) put("feed"+i,{})
        slots.forEach(function(entry){
            if (saved.indexOf(entry.id)<0) { select(entry.slot); erase() }
        })
        sync()
    }
}
