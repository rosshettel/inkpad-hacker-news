const assert=require("node:assert/strict")
const vm=require("node:vm")
const fs=require("node:fs")
for (const mod of ["HackerNews","Comments","Paper","Cache"])
    vm.runInThisContext(fs.readFileSync(`qml/${mod}.js`,"utf8"),{filename:mod})

assert.deepEqual(ids([12,4,12,null,"3",0,-1,4.5,8]),[12,4,8])
assert.equal(item({id:2,title:"Wrong"},3,false),null)
assert.equal(item({id:3,title:"Gone",dead:true},3,false),null)
assert.equal(item({id:3,title:"Title",url:"file:///tmp/a"},3,false).url,"")
assert.equal(domain("https://www.Example.COM:443/foo"),"example.com")
for (const bad of ["file:///etc","javascript:alert(1)","https://a@b.co","https://test\\evil/"])
    assert.equal(domain(bad),"")
assert.equal(age(1,3601000),"1h")
assert.equal(age(1,86401000),"1d")
assert.equal(age(1,61000),"1m")
assert.equal(decode("A&amp;B &#x27; &#128578; &lt;p&gt;"),"A&B ' 🙂 <p>")
const txt=blocks('<p>I <i>like</i> <a href="https://example.org/?a&amp;b">this</a> &lt;tag&gt;<pre><code>a\n    b</code></pre>')
assert.equal(txt[1].text,"a\n    b")
assert.equal(txt[0].spans[1].link,"https://example.org/?a&b")
assert.equal(styled({...txt[0],local:0}),'I <i>like</i> <a href="1">this</a> &lt;tag&gt;')
const story={id:1,kids:[42,3],text:"Ask HN"}
const nodes={42:item({id:42,deleted:true,kids:[4,5]},42,true),
    4:{id:4,kids:[42]},5:{id:5,kids:[]},3:{id:3,kids:[]}}
const order=t=>t.rows.map(r=>r.node.id)
assert.deepEqual(order(flatten(story,nodes,{},0)),[1,42,4,5,3])
assert.deepEqual(order(flatten(story,nodes,{42:true},0)),[1,42,3])
assert.deepEqual(order(flatten(story,nodes,{},1)),[3])
assert.deepEqual(order(flatten(story,nodes,{},0,true)),[42,4,5,3])
delete nodes[4]
const pending=flatten(story,nodes,{},0)
assert.deepEqual(order(pending),[1,42])
assert.deepEqual(pending.need,[4])

const measure=s=>Array.from(s).length
const text="First words. constructor __proto__ https://example.org/"+"🙂".repeat(90)+" last."
for (let w=3;w<70;w++) {
    const pages=paginate([{blocks:[{text}]}],w+18,20,37,10,measure)
    assert.equal(pages.flatMap(p=>p.lines).map(l=>l.text).join("").replace(/\s/g,""),text.replace(/\s/g,""))
    pages.forEach((p,i)=>{
        assert.equal(pageAt(pages,p.start),i)
        for (const line of p.lines) {
            assert.ok(line.y+line.h<=(i ? 37 : 20))
            assert.ok(measure(line.text)<=w)
        }
    })
}
const long=paginate([{node:{id:4},blocks:[{text:text.repeat(5)}]}],100,220,220,40,measure,72)
assert.ok(long.length>2 && long[1].lines[0].continued)
const code=wrap(txt[1],60,measure)
assert.equal(code[1].text,"    b")
let slots=[]
for (let id=1;id<=100;id++) slots=allocate(slots,id,[1],4)
assert.deepEqual(slots.map(s=>s.id),[100,99,98,1])
assert.equal(slots[3].slot,0)
assert.equal(new Set(slots.map(s=>s.slot)).size,4)
assert.deepEqual(recent([1,2,3],2,2),[2,1])
console.log("HN parsing, markup, tree traversal, pagination and cache tests passed")
