function check(ok,label){checks++;if(!ok){print "FAIL: partial state "label>"/dev/stderr";exit 1}}
function init(first,window){return pr_send_init(s,first,window,0)}
function ack(cum,window,now){return sctp_send_ack(s,cum,window,g,0,now)}
BEGIN{
    check(init(0,65536)&&pr_send_queue(s,0,2,0,0),"zero lifetime queue")
    check(pr_send_start(s,0,1,0,0,0,0,1,1)==-2&&!s["count"]&&s["next"]==0,"expired before TSN assignment")
    check(pr_send_start(s,0,1,0,0,0,0,1,1)==-2&&pr_send_close(s,0),"cancelled queue retirement")
    check(pr_send_queue(s,1,0,0,0)&&!pr_send_cancel(s,1,0),"reliable message cannot abandon")
    slot=pr_send_start(s,1,1,0,0,0,0,1,1)
    check(slot==0&&!pr_send_close(s,1)&&ack(0,65536,1)==2&&pr_send_close(s,1),"reliable metadata survives until cumulative ACK")
    check(!s["messages"],"message registry drains")
    check(init(0,0)&&pr_send_queue(s,0,2,100,0),"closed window")
    check(pr_send_start(s,0,1024,99,0,0,0,1,1)==-1&&!s["count"],"flow-controlled message remains unassigned")
    check(pr_send_expire(s,100)==1&&s["next"]==0&&!("forward" in s)&&pr_send_close(s,0),"queued expiration needs no FORWARD")
    check(init(10,65536)&&pr_send_queue(s,0,2,50,0),"gap-acked message")
    for(i=0;i<3;i++)check(pr_send_start(s,0,1,0,0,0,0,1,i==2)==i,"fragment assignment")
    g[1,"start"]=2;g[1,"end"]=3
    check(sctp_send_ack(s,9,65536,g,1,1)==1&&s["flight"]==20,"gap receipt removes flight only")
    cwnd=s["cwnd"]
    check(pr_send_expire(s,50)==1&&!s["flight"]&&s["window"]==65536&&s["count"]==3,"whole-message abandonment includes gap ACKs")
    check(ack(9,32768,51)==1&&!s["flight"]&&s["window"]==32768&&s["cwnd"]==cwnd,"withdrawn gap ACK cannot resurrect abandoned flight")
    check(pr_send_emit(s,p,5001,5000,102,51,1200)==24&&ack(12,65536,52)==2&&s["cwnd"]==cwnd,"skip ACK grants no congestion credit")
    check(pr_send_close(s,0),"abandoned metadata drains")
    check(init(0,65536)&&pr_send_queue(s,0,2,10,0),"unsent marker ACK case")
    check(pr_send_start(s,0,1,0,0,0,0,1,0)==0&&ack(0,65536,1)==2&&pr_send_expire(s,10)==1,"reserve marker after acknowledged prefix")
    check(ack(1,65536,11)==-2&&s["failed"]&&s["violation"]=="unsent","marker cannot be acknowledged before FORWARD emission")
    check(init(0,65536)&&pr_send_queue(s,0,0,0,0)&&pr_send_queue(s,1,2,100,0)&&pr_send_queue(s,2,0,0,0),"full ring case")
    s["cwnd"]=65536
    for(i=0;i<63;i++)check(pr_send_start(s,0,1,0,0,0,0,1,i==62)==i,"fill reliable prefix")
    check(pr_send_start(s,1,1,0,0,0,1,1,0)==63&&s["count"]==64,"unfinished tail fills ring")
    check(pr_send_expire(s,100)==1&&s["m",1,"tail"]&&s["tail-message"]==2&&s["count"]==64,"terminal marker waits for a free slot")
    check(pr_send_start(s,2,1,100,0,0,2,1,1)==-1,"later DATA cannot interleave with pending terminal marker")
    check(ack(62,65536,101)==2&&s["count"]==2&&s[0,"virtual"]&&s[0,"tsn"]==64&&!s["building"],"ACK releases room and appends terminal marker")
    check(pr_send_close(s,0)&&pr_send_start(s,2,1,102,0,0,2,1,1)==1&&s[1,"tsn"]==65,"later message follows marker")
    check(pr_send_emit(s,p,5001,5000,102,102,1200)==24&&be_get(p,17,4)==64,"FORWARD stops before reliable DATA")
    check(ack(65,65536,103)==2&&pr_send_close(s,1)&&pr_send_close(s,2)&&!s["messages"]&&!s["count"],"full ring completion")
    check(init(0,65536),"registry bound");ok=1
    for(i=0;i<128;i++)if(!pr_send_queue(s,i,2,0,0))ok=0
    check(ok&&s["messages"]==128&&!pr_send_queue(s,128,2,0,0)&&pr_send_expire(s,0)==128&&!s["count"],"128 queued expirations remain bounded and unassigned")
    ok=1;for(i=0;i<128;i++)if(!pr_send_close(s,i))ok=0
    check(ok&&!s["messages"]&&pr_send_queue(s,0,0,0,0),"registry slots reuse after retirement")
    print "PASS: queued expiry, reliable protection, reversible gaps, marker ACK safety and full-ring terminal scheduling ("checks" checks)"
}
