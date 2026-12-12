function decode(s) {
    var names={amp:"&",lt:"<",gt:">",quot:'"',apos:"'",nbsp:" ",hellip:"…",
        ldquo:"“",rdquo:"”",lsquo:"‘",rsquo:"’",ndash:"–",mdash:"—",copy:"©"}
    return s.replace(/&(#x[\da-f]+|#\d+|\w+);/gi,function(all,key) {
        if (key[0]!=="#") return Object.prototype.hasOwnProperty.call(names,key) ? names[key] : all
        var c=key[1].toLowerCase()==="x" ? parseInt(key.slice(2),16) : Number(key.slice(1))
        return c>0 && c<=0x10ffff && !(c>=55296 && c<=57343) ? String.fromCodePoint(c) : "�"
    })
}
// Tokenize the small HN markup vocabulary. No input markup reaches a Text item.
function blocks(html) {
    var result=[], text="", spans=[], pre=false, italic=false, link=""
    function flush() {
        if (text.trim()) result.push({text:text,spans:spans,kind:pre ? "code" : "body"})
        text=""; spans=[]
    }
    ;(html || "").split(/(<[^>]*>)/g).forEach(function(token) {
        if (token[0]==="<" && token.endsWith(">")) {
            var tag=token.toLowerCase().match(/^<(\/?\w+)/)
            if (!tag) return
            switch(tag[1]) {
            case "p": case "/p": case "br": flush(); break
            case "pre": case "/pre": flush(); pre=tag[1]==="pre"; break
            case "i": case "em": italic=true; break
            case "/i": case "/em": italic=false; break
            case "a":
                var href=token.match(/\bhref=["'](https?:\/\/[^"'\s\\]+)["']/i)
                link=href ? decode(href[1]) : ""
                break
            case "/a": link=""; break
            }
            return
        }
        var part=decode(token).replace(/\r/g,"").replace(/\t/g,"    ")
        if (!pre) part=part.replace(/\s+/g," ")
        if (italic || link) spans.push({from:text.length,to:text.length+part.length,italic:italic,link:link})
        text+=part
    })
    flush()
    return result
}
// Stop the printable prefix at the first unknown child; collect siblings
// beyond that point only as candidates for the next bounded request.
function flatten(story,items,folded,root,skipPost) {
    var stack=[], seen={}, rows=[], need=[]
    function push(node,depth,top) {
        if (folded[node.id]) return
        for (var i=node.kids.length-1;i>=0;i--) {
            if (!depth && i<root) break
            stack.push({id:node.kids[i],parent:node.id,depth:depth,top:depth ? top : i})
        }
    }
    if (!root && !skipPost && story.text) rows.push({node:story,depth:0,top:-1,post:true})
    push(story,0,0)
    while (stack.length && need.length<8) {
        var row=stack.pop()
        if (seen[row.id] || row.id===story.id) continue
        seen[row.id]=true
        var node=items[row.id]
        if (!node) { need.push(row.id); continue }
        if (!need.length) {
            row.node=node
            rows.push(row)
        }
        push(node,row.depth+1,row.top)
    }
    return {rows:rows,need:need}
}
