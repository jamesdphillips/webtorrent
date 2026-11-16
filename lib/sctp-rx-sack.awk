# Gap and duplicate reports, clipped to the caller's packet budget.
function sctp_rx_sack(s,r,source,dest,tag,budget,    n,gaps,dups,limit,i,start,t,j) {
    if (!("capacity" in s) || budget<28 || budget>4096 || budget!=int(budget) || s["failed"]) return 0
    n=sctp_sack(r,source,dest,tag,s["cum"],s["capacity"]-s["used"])
    if (!n) return 0
    limit=(s["high"]-s["cum"]+4294967296)%4294967296
    gaps=0; i=1
    while (i<=limit && n+4<=budget) {
        t=(s["cum"]+i)%4294967296
        if (!(("seen",t) in s)) { i++; continue }
        start=i
        while (i<limit && (("seen",(s["cum"]+i+1)%4294967296) in s)) i++
        be_put(r,n+1,start,2); be_put(r,n+3,i,2)
        n+=4; gaps++; i++
    }
    dups=0
    for (j=1; j<=s["dups"]; j++) {
        if (n+4<=budget) { be_put(r,n+1,s["dup",j],4); n+=4; dups++ }
        delete s["dup",j]
    }
    s["dups"]=0
    be_put(r,25,gaps,2); be_put(r,27,dups,2); be_put(r,15,n-12,2)
    sctp_checksum(r,n)
    return n
}
