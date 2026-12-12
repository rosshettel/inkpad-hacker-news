// Executes on a private, blank WebEngine page. Nothing from the publisher
// is attached to the live document, including scripts, frames and styles.
function extractArticle(html,url) {
    try {
        const doc=document.implementation.createHTMLDocument("")
        doc.documentElement.innerHTML=html
        doc.querySelectorAll("base,iframe,object,embed,form,template").forEach(n=>n.remove())
        const base=doc.createElement("base")
        base.href=url
        doc.head.prepend(base)
        const result=new Readability(doc,{maxElemsToParse:35000,charThreshold:160,
            serializer:node=>node}).parse()
        if (!result || result.length<100) return null
        const blocks=[]
        let total=0, images=0
        function add(kind,text) {
            text=kind==="code" ? text.replace(/\r/g,"").replace(/\t/g,"    ").trimEnd() :
                text.replace(/\s+/g," ").trim()
            if (!text) return
            total+=text.length
            blocks.push({kind,text})
        }
        function walk(node,quote=false) {
            if (total>240000 || blocks.length>3000) throw Error("Too long")
            const tag=node.tagName
            if (tag==="PRE") return add("code",node.textContent)
            if (/^H[1-6]$/.test(tag)) return add("heading",node.textContent)
            if (tag==="IMG") {
                try {
                    const src=new URL(node.getAttribute("src") || node.getAttribute("data-src"),url)
                    if (src.protocol==="https:" && src.origin===new URL(url).origin &&
                            /\.(png|jpe?g|webp)$/i.test(src.pathname) && !src.username && !src.password &&
                            src.href.length<2048 && images++<12) {
                        const ratio=Number(node.getAttribute("width"))/Number(node.getAttribute("height"))
                        blocks.push({kind:"image",src:src.href,text:node.alt.slice(0,200),
                            ratio:ratio>0.3 && ratio<4 ? ratio : 1.6})
                    }
                } catch(e) {}
                return
            }
            const kind=quote || tag==="BLOCKQUOTE" ? "quote" : "body"
            let text=tag==="LI" ? "• " : ""
            for (const child of node.childNodes) {
                if (child.nodeType===3) text+=child.textContent
                else if (child.nodeType===1) {
                    if (/^(P|PRE|H[1-6]|LI|UL|OL|BR|FIGURE|FIGCAPTION|IMG|BLOCKQUOTE|DIV|SECTION|ARTICLE|TABLE|TR|PICTURE)$/.test(child.tagName)
                        || child.querySelector("img,pre,p,li")) {
                        if (text.trim()!=="•") add(kind,text)
                        text=""
                        walk(child,kind==="quote")
                    } else text+=child.textContent
                }
            }
            add(kind,text)
        }
        walk(result.content)
        if (total<100 || total>240000) return null
        return {title:(result.title || "").slice(0,250),author:(result.byline || "").slice(0,110),
            date:(result.publishedTime || "").slice(0,10),blocks}
    } catch(e) { return null }
}
