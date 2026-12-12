// A stable slot owns all reading data for one submission. Move only the
// index on access. The most recent unpinned entry can always be reopened.
function allocate(index,id,saved,limit) {
    var rows=index.slice()
    var i=rows.findIndex(function(r){return r.id===id})
    var entry
    if (i>=0) entry=rows.splice(i,1)[0]
    else {
        var slot=rows.length
        if (slot>=limit) {
            i=rows.length-1
            while (i>=0 && saved.indexOf(rows[i].id)>=0) --i
            if (i<0) throw Error("No free cache slots")
            slot=rows.splice(i,1)[0].slot
        }
        entry={slot:slot,id:id}
    }
    rows.unshift(entry)
    return rows
}
function recent(ids,id,limit) {
    return [id].concat(ids.filter(function(n){return n!==id})).slice(0,limit)
}
