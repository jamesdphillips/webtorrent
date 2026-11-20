# Caller supplies authenticated association packets. -2 requires association abort.
function sctp_send_packet(s,p,n,at,now,    len,ng,nd,g,i,start,last,cum,span,dup){
    if(!sctp_send_time(s,now)||at<13||at!=int(at)||at+15>n||p[at]!=3)return 0
    len=be_get(p,at+2,2);ng=be_get(p,at+12,2);nd=be_get(p,at+14,2)
    if(len<16||len!=16+4*(ng+nd)||at+len-1>n)return 0
    cum=be_get(p,at+4,4)
    if(sctp_send_delta(cum,s["ack"])>=2147483648)return 0
    span=sctp_send_delta(s["next"],(cum+1)%4294967296)
    for(i=1;i<=ng;i++){
        g[i,"start"]=be_get(p,at+12+4*i,2);g[i,"end"]=be_get(p,at+14+4*i,2)
    }
    for(i=1;i<=nd;i++){
        dup=sctp_send_delta(be_get(p,at+12+4*ng+4*i,4),cum)
        if((dup<2147483648&&dup>span)||!pr_send_tsn_safe(s,be_get(p,at+12+4*ng+4*i,4))){s["failed"]=1;s["violation"]="unsent";return -2}
    }
    return sctp_send_ack(s,cum,be_get(p,at+8,4),g,ng,now)
}
function sctp_send_ack(s,cum,window,g,ng,now,    delta,span,i,start,last){
    if(!sctp_send_time(s,now)||!sctp_send_uint(cum,4294967295)||!sctp_send_uint(window,4294967295)||!sctp_send_uint(ng,65535))return 0
    delta=sctp_send_delta(cum,s["ack"]);if(delta>=2147483648)return 0
    if(delta>s["count"]){s["failed"]=1;s["violation"]="unsent";return -2}
    span=s["count"]-delta
    for(i=1;i<=ng;i++){
        start=g[i,"start"];last=g[i,"end"]
        if(!sctp_send_uint(start,65535)||!start||!sctp_send_uint(last,65535)||last<start||(i>1&&start<=g[i-1,"end"]))return 0
        if(last>span){s["failed"]=1;s["violation"]="unsent";return -2}
    }
    if(!pr_send_ack_safe(s,cum,g,ng)){s["failed"]=1;s["violation"]="unsent";return -2}
    return sctp_send_receipt(s,cum,window,g,ng,now,delta)
}
function sctp_send_gapped(g,ng,offset,    i){
    for(i=1;i<=ng;i++){if(offset<g[i,"start"])return 0;if(offset<=g[i,"end"])return 1}
    return 0
}
