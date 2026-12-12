var titles=[
    ["How I built a search engine for a million books","notes.example.org"],
    ["The surprisingly subtle art of a good diff","smalltools.dev"],
    ["Ask HN: What software have you used every day for a decade?",""],
    ["Show HN: A pocket atlas of the night sky, built with open data","skyatlas.example"],
    ["The lost craft of drawing a railway timetable","transitmap.org"],
    ["SQLite on a microcontroller","embeddednotes.com"],
    ["What happens when you type a character into a terminal?","terminal.pub"],
    ["Making a paper map from a lidar scan","cartography.org"],
    ["Ask HN: How do you keep personal research notes?",""],
    ["Show HN: I turned my old laptop into a typewriter","type.example"],
    ["A field guide to database indexes","dbnotes.example"],
    ["Five decades of weather satellite imagery","science.example"],
    ["Debugging with pencil and paper","journal.example"],
    ["An interactive essay on Fourier transforms","math.example"]
]
var users=["mapmaker","recurse","portolan","nova","bytewise","southbank","kepler"]
var now=Math.floor(Date.now()/1000)
function response(url) {
    var match=url.match(/item\/(\d+)/)
    if (!match) {
        var all=titles.map(function(t,i){return i+1})
        if (url.includes("askstories")) return [3,9]
        if (url.includes("showstories")) return [4,10]
        if (url.includes("jobstories")) return null
        if (url.includes("newstories")) return all.reverse()
        if (url.includes("beststories")) return all.slice(4).concat(all.slice(0,4))
        return all
    }
    var id=Number(match[1]), i=id-1
    if (id<100) {
        var text=id===3 ? "For me it’s a plain text editor. I still have my first configuration file.<p>What has survived several computers, jobs &amp; operating systems for you?":
            id===4 ? "I built this for my daughter. The entire catalogue fits in 8 MB, so you can use it far from a phone signal." :
            id===9 ? "I want something I can open in twenty years. Is plain text enough?" : ""
        var first=id===3 ? 200 : 100
        return {id:id,type:"story",by:users[i%7],time:now-(i%7+1)*3920,score:[482,318,206,162,98,85,74][i%7],
            title:titles[i][0],url:titles[i][1] ? "https://"+titles[i][1]+"/notes" : "",text:text,
            kids:[first,120,121,122,123,124,125,126,127,128,129,130],descendants:[31,72,146,57,23,12,69][i%7]}
    }
    if (id>=200) {
        var answers=[
            "I wrote a little shell script in 2008 to open a dated text file every morning. The whole thing is five lines long. It has outlasted every computer I’ve owned.",
            "The nice thing about this is that search gets better every time you upgrade your tools. Have you ever needed an index?",
            "No, just ripgrep. I put the project name on the first line so I can find it again.",
            "I do something similar, but keep one file per week. It’s useful to see the previous day’s unfinished notes."
        ]
        return {id:id,type:"comment",by:users[(id-200)%7],time:now-8320+(id-200)*712,
            kids:id===200 ? [201,203] : id===201 ? [202] : [],text:answers[id-200]}
    }
    var comments=[
        "I worked on a similar project in a public library. The hard part wasn&#x27;t indexing the books. It was deciding which edition to show first.<p>Someone looking for a <i>particular</i> translation has quite different needs from someone looking for a good place to start.",
        "We ran into this with poetry. A title can refer to the poem, a collection, or a line in an entirely different work.",
        "Did you keep the original page numbers? That made a big difference for us when comparing editions.",
        "Yes. We stored the page and the offset together. See <a href=\"https://example.org/notes\">the notes</a> for the schema.<pre><code>SELECT page, offset\n  FROM entries\n WHERE book_id = 42;</code></pre>",
        "This is where a small, boring database really shines. No service to keep running &amp; no upgrade cycle.",
        "One detail worth preserving is the difference between a blank page and a missing page."
    ]
    return {id:id,type:"comment",by:users[(id+1)%7],time:now-3200+(id-100)*77,deleted:id===105,
        kids:id<119 ? [id+1] : [],text:id===120 ? Array(22).join(comments[0]+"<p>") :
        id===107 ? "https://example.org/"+Array(220).join("x") : comments[(id-100)%6]}
}
function article(post) {
    if (post.id===14) return null
    var body=[
        {text:"The first book I indexed was a directory of railway stations published in 1897. The second was another copy of the same directory, this time with a handwritten note in the margin."},
        {text:"I wanted to find that note again. A year later, I had a search engine that could look through a million books on a second-hand laptop."},
        {kind:"heading",text:"Start with the smallest index"},
        {text:"A search index is a map from words to places. For a first pass, a place can be as simple as the number printed at the foot of a page."},
        {kind:"code",text:"for page in book.pages:\n    for word in tokens(page):\n        index[word].append(page.number)"},
        {text:"The surprise came when I plotted the size of the index against the number of books. Most of the space went to words I would never search for."},
        {kind:"quote",text:"Keep the page, not just the sentence. The line before it may be the one you are looking for."}
    ]
    for (var i=0;i<12;i++) body.push({text:"In the reading room, the catalogue occupied an entire wall. Each drawer held a few thousand cards, ordered by hand. I began to think of the disk as another set of drawers, and the problem as one of opening as few of them as possible."})
    return {author:"Mira Ellis",date:"2026-12-11",blocks:body}
}
