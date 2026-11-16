# Free payload separately from receipt markers: delivered gaps stay acknowledged.
function sctp_rx_forget(s,t,revoke,    i,sid,seq) {
    sid=s["sid",t]; seq=s["ssn",t]
    for (i=1; i<=s["len",t]; i++) delete s["b",t,i]
    s["used"]-=s["len",t]
    if ((("begin",sid,seq) in s) && s["begin",sid,seq]==t) delete s["begin",sid,seq]
    if ((("end",sid,seq) in s) && s["end",sid,seq]==t) delete s["end",sid,seq]
    delete s["len",t]; delete s["sid",t]; delete s["ssn",t]
    delete s["ppid",t]; delete s["flags",t]
    if (revoke) delete s["seen",t]
}
# Returns bytes, 0 if incomplete/out of stream order, -1 on bad fragment layout.
function sctp_rx_take(s,sid,out,    key,seq,first,last,count,i,t,want,total,j) {
    for (key in out) delete out[key]
    if (s["failed"] || sid<0 || sid>=s["streams"] || sid!=int(sid)) return -1
    seq=s["next",sid]+0
    if (!(("begin",sid,seq) in s) || !(("end",sid,seq) in s)) return 0
    first=s["begin",sid,seq]; last=s["end",sid,seq]
    count=(last-first+4294967296)%4294967296
    if (count>=s["capacity"]) { s["failed"]=1; return -1 }
    for (i=0; i<=count; i++) {
        t=(first+i)%4294967296
        if (!(("len",t) in s)) {
            if ((t-s["cum"]+4294967296)%4294967296<2147483648 && t!=s["cum"]) return 0
            s["failed"]=1; return -1
        }
        want=(count==0) ? 3 : ((i==0) ? 2 : ((i==count) ? 1 : 0))
        if (s["sid",t]!=sid || s["ssn",t]!=seq || s["flags",t]!=want) {
            s["failed"]=1; return -1
        }
    }
    out["stream"]=sid; out["ssn"]=seq; out["ppid"]=s["ppid",first]
    total=0
    for (i=0; i<=count; i++) {
        t=(first+i)%4294967296
        for (j=1; j<=s["len",t]; j++) out[++total]=s["b",t,j]
        sctp_rx_forget(s,t,0)
    }
    s["next",sid]=(seq+1)%65536
    return total
}
