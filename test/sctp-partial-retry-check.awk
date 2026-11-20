function check(ok,label){checks++;if(!ok){print "FAIL: partial retry "label>"/dev/stderr";exit 1}}
function init(limit,    i){
    if(!pr_send_init(s,0,65536,0)||!pr_send_queue(s,0,1,limit,0))return 0
    for(i=0;i<4;i++)if(pr_send_start(s,0,1024,0,0,0,0,1,i==3)!=i)return 0
    return 1
}
function fast(    i){
    g[1,"start"]=2
    for(i=2;i<=4;i++){g[1,"end"]=i;check(sctp_send_ack(s,4294967295,65536,g,1,i*10)==1,"distinct gap reports")}
}
BEGIN{
    check(init(0)&&pr_send_tick(s,1000)==1&&s["cwnd"]==1040&&s["rto"]==2000,"zero-retry timeout congestion/backoff")
    check(pr_send_retry(s,0,1000)==2&&!s["retransmissions"]&&!s["marked"]&&!s["flight"],"zero retry abandons every fragment")
    check(s["errors"]==1&&s["m",0,"cancelled"]&&s["forward"]==3,"abandonment preserves path error accounting")
    check(pr_send_emit(s,p,5001,5000,102,1000,1200)==24&&s["due"]==3000,"FORWARD owns the shared T3")
    for(i=1;i<10;i++){
        now=s["due"];check(pr_send_tick(s,now)==1&&pr_send_emit(s,p,5001,5000,102,now,1200)==24,"bounded FORWARD retries")
    }
    check(pr_send_tick(s,s["due"])==-1&&s["failed"]&&s["rto"]==60000,"silent peer still reaches association failure")
    check(init(0),"zero-retry fast case");fast()
    check(s["fast-events"]==1&&s[0,"marked"]&&pr_send_retry(s,0,40)==2&&!s["retransmissions"],"fast loss enforces zero retries after congestion response")
    check(init(1),"one-retry mixed case");fast()
    check(pr_send_retry(s,0,40)==1&&s[0,"attempts"]==1&&s["retransmissions"]==1,"fast retransmission consumes allowance")
    now=s["due"];check(pr_send_tick(s,now)==1&&s["cwnd"]==1040&&s["rto"]>=2000,"subsequent timeout still backs off")
    check(pr_send_retry(s,0,now)==2&&s["retransmissions"]==1&&!s["marked"]&&!s["flight"],"timer retry shares fast-retry allowance")
    check(pr_send_emit(s,p,5001,5000,102,now,1200)==24,"emit complete message skip")
    check(sctp_send_ack(s,3,65536,g,0,now+1)==2&&pr_send_close(s,0)&&!s["count"]&&!s["due"],"skip completion clears failure state")
    print "PASS: zero/one retry policies, fast plus timer accounting, whole-message abandonment and bounded FORWARD failure ("checks" checks)"
}
