function pr_delta(a,b){return (a-b+4294967296)%4294967296}
function pr_old(a,b){return a==b||pr_delta(a,b)>=2147483648}
function pr_rx_next(s,sid){return (("next",sid) in s)?s["next",sid]:0}
# Caller validates the association, CRC and PR negotiation before this call.
function pr_rx_packet(s,p,n,at,    len,cum,delta,i,sid,seq,want,drop,key,t){
    if(!(("pr") in s)||!s["pr"]||(("failed" in s)&&s["failed"])||at<13||at!=int(at)||at+7>n||p[at]!=192)return -1
    len=be_get(p,at+2,2)
    if(len<8||len%4||at+len-1>n||n>4096)return -1
    cum=be_get(p,at+4,4)
    for(i=at+8;i<at+len;i+=4){
        sid=be_get(p,i,2);seq=be_get(p,i+2,2)
        if(sid>=s["streams"])return -1
        delta=(seq-pr_rx_next(s,sid)+65536)%65536
        if(delta<32768&&(!(sid in want)||delta>(want[sid]-pr_rx_next(s,sid)+65536)%65536))want[sid]=seq
    }
    if(pr_old(cum,s["cum"]))return 2
    for(key in s)if(index(key,"skip" SUBSEP)==1){
        sid=substr(key,length("skip" SUBSEP)+1)+0;seq=s[key];delta=(seq-pr_rx_next(s,sid)+65536)%65536
        if(delta<32768&&(!(sid in want)||delta>(want[sid]-pr_rx_next(s,sid)+65536)%65536))want[sid]=seq
    }
    if(!pr_rx_trim(s,cum,want,drop))return -1
    for(t in drop)sctp_rx_forget(s,t,0)
    for(key in s)if(index(key,"seen" SUBSEP)==1){
        t=substr(key,length("seen" SUBSEP)+1)+0
        if(pr_old(t,cum))delete s[key]
    }
    s["cum"]=cum
    while(("seen",(s["cum"]+1)%4294967296) in s){
        s["cum"]=(s["cum"]+1)%4294967296;delete s["seen",s["cum"]]
    }
    if(pr_old(s["high"],s["cum"]))s["high"]=s["cum"]
    for(sid in want){s["skip",sid]=want[sid];pr_rx_advance(s,sid)}
    return 1
}
# Deliver complete stranded ordered messages before skipping their missing peers.
function pr_rx_advance(s,sid,    limit,seq){
    if(!(("skip",sid) in s))return
    seq=s["next",sid]+0;limit=(s["skip",sid]+1)%65536
    if((s["skip",sid]-seq+65536)%65536>=32768){delete s["skip",sid];return}
    while(seq!=limit&&!(("begin",sid,seq) in s&&("end",sid,seq) in s))seq=(seq+1)%65536
    s["next",sid]=seq
    if(seq==limit)delete s["skip",sid]
}
function pr_rx_take(s,sid,out){pr_rx_advance(s,sid);return sctp_rx_take(s,sid,out)}
