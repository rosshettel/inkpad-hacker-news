var feeds=["Top","New","Best","Ask","Show","Jobs","Saved"]
var base="https://hacker-news.firebaseio.com/v0/"
var batch=8
function endpoint(index) {
    return base+["top","new","best","ask","show","job"][index]+"stories.json"
}
function ids(data) {
    var seen={}
    return Array.isArray(data) ? data.filter(function(id) {
        if (!Number.isSafeInteger(id) || id<=0 || seen[id]) return false
        seen[id]=true
        return true
    }).slice(0,2000) : []
}
function domain(url) {
    var m=/^https?:\/\/([a-z0-9.-]+)(?::\d+)?(?:[/?#][^\s\\]*)?$/i.exec(url)
    return m ? m[1].toLowerCase().replace(/^www\./,"") : ""
}
function item(data,id,comment) {
    if (!data || data.id!==id) return null
    var gone=!!(data.dead || data.deleted)
    if (!comment && (gone || typeof data.title!=="string" || !data.title.trim())) return null
    if (comment && !gone && data.type!=="comment") return null
    function str(v,n) { return typeof v==="string" ? v.slice(0,n) : "" }
    function num(v) { return Number.isSafeInteger(v) && v>0 ? v : 0 }
    var url=str(data.url,4096)
    return {id:id,by:gone ? "[deleted]" : str(data.by,32) || "unknown",
            time:num(data.time),score:num(data.score),descendants:num(data.descendants),
            url:domain(url) ? url : "",title:str(data.title,300),kids:ids(data.kids),
            text:gone ? "[deleted]" : str(data.text,64000),deleted:gone,type:str(data.type,16)}
}
function age(time,now) {
    if (!time) return ""
    var s=Math.max(0,(now || Date.now())/1000-time)
    return s<60 ? "now" : s<3600 ? Math.floor(s/60)+"m" :
        s<86400 ? Math.floor(s/3600)+"h" : Math.floor(s/86400)+"d"
}
function count(n) { return n+" comment"+(n===1 ? "" : "s") }
