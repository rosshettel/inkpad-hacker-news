import QtQuick
import "HackerNews.js" as HN
import "Sample.js" as Sample
import "Device.js" as Device

Item {
    id: net
    property var tasks: []
    property var running: []
    property int epoch: 0
    function cancel() {
        ++epoch
        tasks=[]
        var old=running
        running=[]
        clock.stop()
        old.forEach(function(t){t.xhr.abort()})
    }
    function fetch(url,callback,html) {
        tasks.push({url:url,callback:callback,html:html,ticket:epoch})
        pump()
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
        while (tasks.length && running.length<4) start(tasks.shift())
        clock.running=!!running.length
    }
    function finish(t,value) {
        var i=running.indexOf(t)
        if (i<0 || t.ticket!==epoch) return
        running.splice(i,1)
        t.callback(value)
        pump()
    }
    function start(t) {
        running.push(t)
        t.until=Date.now()+16000
        if (Device.demo) {
            t.xhr={abort:function(){}}
            Qt.callLater(function(){net.finish(t,Sample.response(t.url))})
            return
        }
        var xhr=new XMLHttpRequest()
        t.xhr=xhr
        xhr.onreadystatechange=function() {
            if (xhr.readyState!==XMLHttpRequest.DONE) return
            var value=null
            try {
                if (xhr.status===200) {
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
            net.finish(t,value)
        }
        xhr.open("GET",t.url)
        xhr.send()
    }
    Timer {
        id: clock; interval: 1000; repeat: true
        onTriggered: net.running.slice().forEach(function(t) {
            if (Date.now()>=t.until) { net.finish(t,null); t.xhr.abort() }
        })
    }
}
