# One outstanding DATA chunk; millisecond clock, RFC 9260 6.2/6.3.
# This conservative sender is not a full congestion or multi-path manager.
function sctp_tx_init(s,first,window,now,    key) {
    if (first<0 || first>4294967295 || first!=int(first) || window<0 || window>4294967295 || window!=int(window) || now<0 || now!=int(now)) return 0
    for (key in s) delete s[key]
    s["ack"]=(first+4294967295)%4294967296
    s["window"]=window; s["clock"]=now; s["rto"]=1000
    return 1
}
function sctp_tx_start(s,tsn,bytes,now) {
    if (s["active"] || s["failed"] || now<s["clock"] || now!=int(now)) return 0
    if (tsn!=(s["ack"]+1)%4294967296 || bytes<1 || bytes>1024 || bytes!=int(bytes) || bytes>s["window"]) return 0
    s["clock"]=now; s["tsn"]=tsn; s["bytes"]=bytes; s["sent"]=now
    s["window"]-=bytes; s["active"]=1; s["retries"]=0
    s["due"]=now+s["rto"]
    return 1
}
function sctp_tx_sample(s,rtt,    error) {
    if (!("srtt" in s)) { s["srtt"]=rtt; s["var"]=rtt/2 }
    else {
        error=s["srtt"]-rtt; if (error<0) error=-error
        s["var"]=0.75*s["var"]+0.25*error
        s["srtt"]=0.875*s["srtt"]+0.125*rtt
    }
    if (s["var"]==0) s["var"]=1
    s["rto"]=s["srtt"]+4*s["var"]
    if (s["rto"]<1000) s["rto"]=1000
    if (s["rto"]>60000) s["rto"]=60000
}
# 0: stale/invalid, 1: window update, 2: current DATA acknowledged.
function sctp_tx_ack(s,cum,window,now,    delta,left,rtt) {
    if (s["failed"] || now<s["clock"] || now!=int(now) || cum<0 || cum>4294967295 || cum!=int(cum) || window<0 || window>4294967295 || window!=int(window)) return 0
    delta=(cum-s["ack"]+4294967296)%4294967296
    if (delta>1 || (delta==1 && !s["active"])) return 0
    s["clock"]=now
    if (delta==1) {
        rtt=now-s["sent"]
        if (!s["retries"] && rtt>0) sctp_tx_sample(s,rtt)
        s["ack"]=cum; s["active"]=0; s["due"]=0
    }
    left=s["active"] ? s["bytes"] : 0
    s["window"]=(window>left) ? window-left : 0
    return delta+1
}
# 0: wait, 1: retransmit the same chunk, -1: retry limit or bad clock.
function sctp_tx_tick(s,now) {
    if (s["failed"] || now<s["clock"] || now!=int(now)) return -1
    s["clock"]=now
    if (!s["active"] || now<s["due"]) return 0
    if (s["retries"]>=10) { s["failed"]=1; return -1 }
    s["retries"]++
    s["rto"]*=2; if (s["rto"]>60000) s["rto"]=60000
    s["due"]=now+s["rto"]
    return 1
}
