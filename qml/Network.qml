import QtQuick
import "HackerNews.js" as HN
import "Sample.js" as Sample
import "Device.js" as Device

Item {
    id: net
    property var tasks: []
    property var running: []
    property int epoch: 0
    property int serial: 0
    property var wifi: typeof nativeWifi === "undefined" ? null : nativeWifi
    property bool paused: false
    property int checking: 0
    Connections {
        target: net.wifi
        function onChecked(id,ready) {
            var t=net.running.find(function(task){return task.id===id})
            if (!t) return
            --net.checking
            t.waiting=false
            if (ready && !t.probeOnly) net.send(t)
            else net.finish(t,null)
        }
    }
    Connections {
        target: Qt.application
        function onStateChanged() {
            var state=Qt.application.state
            if (state===Qt.ApplicationSuspended || state===Qt.ApplicationHidden) net.pause()
            else if (state===Qt.ApplicationActive) net.resume()
        }
    }
    function pause() {
        paused=true
        clock.stop()
        var old=running
        running=[]
        tasks=old.concat(tasks)
        old.forEach(stopTask)
        if (wifi) wifi.stop()
    }
    function resume() {
        if (wifi) wifi.resume()
        paused=false
        pump()
    }
    function stopTask(t) {
        if (t.waiting) --checking
        t.waiting=false
        if (wifi) wifi.release(t.id)
        t.id=0
        if (t.xhr) { t.xhr.abort(); t.xhr=null }
        if (t.image) t.image.source=""
    }
    function cancel() {
        ++epoch
        tasks=[]
        var old=running
        running=[]
        clock.stop()
        old.forEach(stopTask)
    }
    function ensureStartupConnection() {
        // An uncached feed already requested Wi-Fi during front.load().
        if (!wifi || Device.demo || running.length || tasks.length) return
        tasks.push({url:HN.base,probeOnly:true,ticket:epoch})
        pump()
    }
    function fetch(url,callback,html) {
        tasks.push({url:url,callback:callback,html:html,ticket:epoch})
        pump()
    }
    function loadImage(image,url) {
        tasks.push({url:url,image:image,ticket:epoch})
        pump()
    }
    function dropImage(image) {
        tasks=tasks.filter(function(t){return t.image!==image})
        var t=running.find(function(task){return task.image===image})
        if (t) {
            running.splice(running.indexOf(t),1)
            stopTask(t)
            pump()
        }
    }
    function imageDone(image,ok) {
        var t=running.find(function(task){return task.image===image})
        if (t && !t.waiting) finish(t,null,!ok)
    }
    function items(ids,comment,done) {
        var left=ids.length, result={}
        if (!left) { done(result); return }
        ids.forEach(function(id) {
            fetch(HN.base+"item/"+id+".json",function(value) {
                result[id]=HN.item(value,id,comment)
                if (--left===0) done(result)
            })
        })
    }
    function pump() {
        if (paused) return
        while (tasks.length && running.length<4) start(tasks.shift())
        clock.running=!!running.length
    }
    function finish(t,value,retry) {
        var i=running.indexOf(t)
        if (i<0 || t.ticket!==epoch) return
        running.splice(i,1)
        var id=t.id
        try {
            if (retry && !t.retried) {
                console.log("Retrying GET after network failure")
                t.retried=true
                if (t.image) t.image.source=""
                tasks.unshift(t)
            } else if (t.callback) t.callback(value)
        } finally {
            pump()
            if (wifi) wifi.release(id)
        }
    }
    function start(t) {
        running.push(t)
        t.id=++serial
        t.until=Date.now()+30000
        if (Device.demo && !t.image) {
            Qt.callLater(function(){net.finish(t,Sample.response(t.url))})
            return
        }
        if (wifi) {
            ++checking
            t.waiting=true
            wifi.prepare(t.id,t.url)
        } else send(t)
    }
    function send(t) {
        t.until=Date.now()+16000
        if (t.image) { t.image.source=t.url; return }
        var xhr=new XMLHttpRequest()
        var id=t.id
        t.xhr=xhr
        xhr.onreadystatechange=function() {
            if (id!==t.id || xhr.readyState!==XMLHttpRequest.DONE) return
            var value=null, status=0
            try {
                status=xhr.status
                if (status===200) {
                    var body=xhr.responseText
                    if (t.html && body.length>3000000 && body.length<10000000)
                        body=body.replace(/data:image\/[^;,]{1,40};base64,[a-z0-9+/=\r\n]+/gi,"")
                    if (!t.html && body==="null" && /\/item\/[0-9]+\.json$/.test(t.url))
                        value={deleted:true,id:Number(t.url.match(/(\d+)\.json$/)[1])}
                    else if (body.length<=(t.html ? 3000000 : 300000))
                        value=t.html ? body : JSON.parse(body)
                    else console.log("Response too large",body.length)
                } else console.log("HTTP status",xhr.status)
            } catch(e) {}
            net.finish(t,value,status===0 || [408,502,503,504].indexOf(status)>=0)
        }
        try {
            xhr.open("GET",t.url)
            xhr.send()
        } catch(e) { net.finish(t,null) }
    }
    Timer {
        id: clock; interval: 1000; repeat: true
        onTriggered: net.running.slice().forEach(function(t) {
            if (Date.now()<t.until || net.running.indexOf(t)<0) return
            console.warn(t.waiting ? "Wi-Fi readiness timeout" : "GET timeout")
            var retry=!t.waiting
            net.stopTask(t)
            net.finish(t,null,retry)
        })
    }
}
