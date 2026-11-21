# Hold post-reset DATA in the existing receive cache, including receipt/credit.
function sctp_rx_defer(s,sid,last){
    if(s["failed"]||sid<0||sid>=s["streams"]||sid!=int(sid)||last<0||last>4294967295||last!=int(last))return 0
    if(("defer",sid) in s)return s["defer",sid]==last
    s["defer",sid]=last;return 1
}
# Caller drains old messages and applies the incoming SSN reset before release.
# Returns held chunk count, or -1 without publishing indexes on conflict.
function sctp_rx_release(s,sid,    key,t,seq,bits,held,begins,ends,count){
    if(s["failed"]||sid<0||sid>=s["streams"]||sid!=int(sid))return -1
    for(key in s)if(index(key,"len" SUBSEP)==1){
        t=substr(key,length("len" SUBSEP)+1)+0
        if(s["sid",t]==sid&&!(("held",t) in s))return -1
    }
    for(key in s)if(index(key,"held" SUBSEP)==1){
        t=substr(key,length("held" SUBSEP)+1)+0
        if(s["sid",t]!=sid)continue
        held[t]=1;seq=s["ssn",t];bits=s["flags",t]
        if(bits>=4)continue
        if((seq-s["next",sid]+65536)%65536>=32768)return -1
        if(bits>=2){
            if((("begin",sid,seq) in s)||(seq in begins))return -1
            begins[seq]=t
        }
        if(bits%2){
            if((("end",sid,seq) in s)||(seq in ends))return -1
            ends[seq]=t
        }
    }
    for(t in held){
        seq=s["ssn",t];bits=s["flags",t]
        if(bits>=6)sctp_rx_unordered_add(s,sid,t)
        else if(bits<4){
            if(bits>=2)s["begin",sid,seq]=t
            if(bits%2)s["end",sid,seq]=t
        }
        delete s["held",t];count++
    }
    delete s["defer",sid];return count+0
}
