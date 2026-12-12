// A page is a list of measured lines. Anchors are source offsets, not
// visual line numbers; reflow and threading use the same layout engine.
function wrap(block,width,measure) {
    var lines=[], text=block.text, code=block.kind==="code"
    var start=0, end=0, used=0
    function emit() {
        var str=text.slice(start,end)
        if (!code) str=str.replace(/\s+$/,"")
        lines.push({text:str,offset:start})
        start=end; used=0
    }
    var tokens=text.match(/\n|[^\S\n]+|[^\s]+/g) || []
    for (var i=0;i<tokens.length;i++) {
        var word=tokens[i]
        if (word==="\n") { emit(); ++end; start=end; continue }
        var gap=!code && /^\s/.test(word)
        var w=measure(word)
        if (used && used+w>width) emit()
        if (!used && gap) { start=end+=word.length; continue }
        if (w>width) {
            for (var j=0;j<word.length;j++) {
                var ch=word[j]
                if (/[\uD800-\uDBFF]/.test(ch) && j+1<word.length) ch+=word[++j]
                var cw=measure(ch)
                if (used && used+cw>width) emit()
                used+=cw; end+=ch.length
            }
        } else { used+=w; end+=word.length }
    }
    if (end>start) emit()
    return lines
}
function paginate(groups,width,firstHeight,height,leading,measure,commentHeader) {
    var pages=[], lines=[], y=0, offset=0, cache=Object.create(null)
    function finish() {
        pages.push({lines:lines,start:lines.length ? lines[0].offset : 0})
        lines=[]; y=0
    }
    function room() { return (pages.length ? height : firstHeight)-y }
    function add(line,h,x,group) {
        line.x=x; line.y=y; line.h=h; line.group=group
        lines.push(line)
        y+=h
    }
    groups.forEach(function(group) {
        var indent=Math.min(4,group.depth || 0)*42
        function header(continued,at) {
            if (group.node) add({kind:"header",continued:continued,offset:at},commentHeader,indent,group)
        }
        if (group.node) {
            if (lines.length) y+=18
            if (room()<commentHeader+leading) finish()
            header(false,offset++)
        }
        if (group.folded) return
        group.blocks.forEach(function(block,i) {
            if (i && lines.length) y+=Math.round(leading*(group.node ? 0.32 : 0.43))
            var kind=block.kind || "body"
            var x=indent+(kind==="quote" ? 42 : 0)
            if (kind==="image") {
                var size=Math.min(height*0.48,width/block.ratio)
                if (room()<size) finish()
                add({kind:kind,src:block.src,text:block.text,offset:offset++},size,x,group)
                return
            }
            var rows=wrap(block,width-x-18,function(word){
                var key=kind+":"+word
                if (cache[key]===undefined) cache[key]=measure(word,kind)
                return cache[key]
            })
            rows.forEach(function(row,j) {
                var h=kind==="heading" ? leading+10 : leading
                if (room()<h+(kind==="heading" && j===rows.length-1 ? leading : 0)) {
                    finish()
                    header(true,offset+row.offset)
                }
                row.kind=kind; row.spans=block.spans || []
                row.local=row.offset; row.offset+=offset
                add(row,h,x,group)
            })
            offset+=block.text.length+1
        })
    })
    if (lines.length) finish()
    return pages
}
function pageAt(pages,offset) {
    var i=pages.length-1
    while (i>0 && pages[i].start>offset) --i
    return Math.max(0,i)
}
function styled(line) {
    function escape(s) { return s.replace(/&/g,"&amp;").replace(/</g,"&lt;").replace(/>/g,"&gt;") }
    var result="",pos=0
    line.spans.forEach(function(span,i) {
        var from=Math.max(0,span.from-line.local),to=Math.min(line.text.length,span.to-line.local)
        if (from>=to) return
        result+=escape(line.text.slice(pos,from))
        var part=escape(line.text.slice(from,to))
        if (span.italic) part="<i>"+part+"</i>"
        if (span.link) part='<a href="'+i+'">'+part+"</a>"
        result+=part; pos=to
    })
    return result+escape(line.text.slice(pos))
}
