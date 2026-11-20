function sctp_send_mark(s,id){
    if(s[id,"gap"]||s[id,"marked"]||s[id,"abandoned"])return 0
    s[id,"marked"]=1;s["marked"]++
    if(s[id,"inflight"]){s["flight"]-=s[id,"wire"];s[id,"inflight"]=0;s["window"]+=s[id,"size"]}
    return 1
}
function sctp_send_retry_slot(s,    i,id){
    for(i=0;i<s["count"];i++){id=(s["head"]+i)%64;if(s[id,"marked"])return id}
    return -1
}
function sctp_send_retry(s,id,now,    oldest){
    if(!sctp_send_time(s,now)||!sctp_send_uint(id,63)||!s[id,"marked"]||id!=sctp_send_retry_slot(s))return 0
    if((s["timeout-hold"]&&s["flight"])||(!s["fast-allow"]&&s["flight"]>=s["cwnd"]))return 0
    oldest=sctp_send_oldest(s);s["clock"]=now;s[id,"marked"]=0;s["marked"]--
    s[id,"inflight"]=1;s[id,"resent"]=1;s["flight"]+=s[id,"wire"];s["retransmissions"]++
    s[id,"attempts"]++
    s["window"]=(s["window"]>s[id,"size"]?s["window"]-s[id,"size"]:0)
    delete s["sample"];s["fast-allow"]=0
    if(!s["due"]||id==oldest)s["due"]=now+s["rto"]
    s["last-send"]=now;s["sent-any"]=1;s["idle-periods"]=0
    return 1
}
# Marks a bounded retry batch; caller emits retries before any fresh DATA.
function sctp_send_tick(s,now,    i,id,probe){
    if(!sctp_send_time(s,now))return -1
    s["clock"]=now;sctp_send_idle(s,now)
    if(!s["due"]||now<s["due"])return 0
    if(s["errors"]>=10){s["failed"]=1;return -1}
    s["errors"]++;s["timeouts"]++;id=sctp_send_oldest(s)
    if(id<0&&!("forward" in s)){s["due"]=0;return 0}
    probe=(id>=0?s[id,"probe"]:0)
    if(!probe){sctp_send_reduce(s,1);s["timeout-hold"]=1;s["recovery"]=0;s["fast-allow"]=0}
    s["rto"]*=2;if(s["rto"]>60000)s["rto"]=60000
    for(i=0;i<s["count"];i++)sctp_send_mark(s,(s["head"]+i)%64)
    s["due"]=0;delete s["sample"]
    if("forward" in s)s["forward-pending"]=1
    return 1
}
