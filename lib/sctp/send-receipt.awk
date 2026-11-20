function sctp_send_receipt(s,cum,window,g,ng,now,delta,    i,id,ack,oldgap,offset,htna,newbytes,oldest,flight,bound,marked,left,newest,probe_acked){
    s["clock"]=now;oldest=sctp_send_oldest(s);flight=s["flight"]
    for(i=0;i<s["count"];i++){
        id=(s["head"]+i)%64;offset=i+1;oldgap=s[id,"gap"]+0
        if(s[id,"abandoned"])continue
        ack=(offset<=delta||sctp_send_gapped(g,ng,offset-delta))
        s[id,"reneged"]=(oldgap&&!ack)
        if(s[id,"probe"]){s["errors"]=0;if(ack)probe_acked=1;if(window>0)s[id,"probe"]=0}
        if(ack){
            if(!s[id,"credited"]){s[id,"credited"]=1;newbytes+=s[id,"wire"];htna=offset}
            if(("sample" in s)&&s["sample"]==id){
                if(!s[id,"resent"]&&now>s["sample-sent"])rto_sample(s,now-s["sample-sent"],1000,60000,1)
                delete s["sample"]
            }
            if(s[id,"inflight"]){s["flight"]-=s[id,"wire"];s[id,"inflight"]=0}
            if(s[id,"marked"]){s[id,"marked"]=0;s["marked"]--}
            s[id,"gap"]=1;s[id,"miss"]=0
        }else{
            s[id,"gap"]=0
            if(oldgap&&!s[id,"marked"]){s[id,"inflight"]=1;s["flight"]+=s[id,"wire"]}
        }
    }
    sctp_send_grow(s,newbytes,flight)
    bound=(s["recovery"]&&delta?s["count"]+1:htna)
    for(i=delta;i<s["count"];i++){
        id=(s["head"]+i)%64
        if(!s[id,"abandoned"]&&!s[id,"gap"]&&!s[id,"fast"]&&!s[id,"marked"]&&(s[id,"reneged"]||i+1<bound)){
            s[id,"miss"]++
            if(s[id,"miss"]>=3){s[id,"fast"]=1;marked+=sctp_send_mark(s,id);s["fast-chunks"]++}
        }
        delete s[id,"reneged"]
    }
    if(marked&&!s["recovery"]){sctp_send_reduce(s,0);s["recovery"]=1;s["exit"]=(s["next"]+4294967295)%4294967296;s["fast-allow"]=1;s["fast-events"]++}
    if(s["recovery"]&&sctp_send_delta(cum,s["exit"])<2147483648){s["recovery"]=0;s["fast-allow"]=0}
    if(!s["marked"])s["fast-allow"]=0
    if(newbytes||delta){s["errors"]=0;s["timeout-hold"]=0}
    s["freed"]=delta
    for(i=0;i<delta;i++){id=(s["head"]+i)%64;sctp_send_forget(s,id);delete s[id,"reneged"]}
    s["head"]=(s["head"]+delta)%64;s["count"]-=delta;s["ack"]=cum;s["active"]=(s["count"]>0)
    pr_send_tail(s);pr_send_advance(s)
    for(i=0;i<s["count"];i++){id=(s["head"]+i)%64;if(!s[id,"abandoned"]&&!s[id,"gap"]&&!s[id,"marked"])left+=s[id,"size"]}
    s["window"]=(window>left?window-left:0)
    if(!window&&(s["advertised"]||!("probe-due" in s)||probe_acked))s["probe-due"]=now+s["rto"]
    s["advertised"]=window
    newest=sctp_send_oldest(s)
    if(newest<0&&!("forward" in s))s["due"]=0
    else if(!s["due"]||newest!=oldest)s["due"]=now+s["rto"]
    if(!s["count"])s["partial"]=0
    return delta?2:1
}
