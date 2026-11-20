function check(ok,label){checks++;if(!ok){print "FAIL: window retry "label>"/dev/stderr";exit 1}}
function init(first,window,    key){for(key in g)delete g[key];return sctp_send_init(s,first,window,0)}
function due(){return int(s["due"])+(s["due"]!=int(s["due"]))}
BEGIN{
    check(init(1,65536),"timeout session")
    for(i=0;i<4;i++)check(sctp_send_start(s,1024,0,0)==i,"initial flight")
    check(sctp_send_tick(s,999)==0&&sctp_send_tick(s,1000)==1,"precise T3 deadline")
    check(s["marked"]==4&&!s["flight"]&&s["cwnd"]==1040&&s["rto"]==2000,"T3 marks flight and backs off")
    check(sctp_send_start(s,1,1000,0)==-1,"retries before new DATA")
    check(!sctp_send_retry(s,2,1000),"lowest marked TSN retries first")
    check(sctp_send_retry(s,0,1000)&&s["due"]==3000&&!sctp_send_retry(s,1,1001),"one packet until successful ACK")
    check(sctp_send_ack(s,1,65536,g,0,1100)==2&&!s["timeout-hold"]&&s["cwnd"]==2080&&!s["srtt"],"ACK restarts slow start without retransmit RTT")
    check(sctp_send_retry(s,1,1100)&&sctp_send_retry(s,2,1100)&&!sctp_send_retry(s,3,1100),"retries obey restarted window")
    check(init(0,0),"probe session")
    check(sctp_send_ack(s,4294967295,0,g,0,500)==1&&s["probe-due"]==1000,"window-only duplicates do not postpone probe")
    check(sctp_send_start(s,1,999,1)==-1&&sctp_send_start(s,1,1000,1)==0,"first probe waits one RTO")
    for(i=0;i<15;i++){
        now=due();check(sctp_send_tick(s,now)==1&&sctp_send_retry(s,0,now),"probe backoff")
        check(sctp_send_ack(s,4294967295,0,g,0,now+1)==1&&!s["errors"]&&s["cwnd"]==4160,"responsive zero window preserves congestion and errors")
    }
    check(s["rto"]==60000&&!s["failed"]&&!s["srtt"],"ceiling and Karn after responsive retry resets")
    check(sctp_send_ack(s,0,0,g,0,now+2)==2&&!s["count"]&&s["probe-due"]==now+60002,"next probe delay after ACK")
    check(sctp_send_start(s,1,now+60001,1)==-1&&sctp_send_start(s,1,now+60002,1)==1,"paced next probe")
    check(init(0,0)&&sctp_send_start(s,1,1000,1)==0,"unanswered probe session")
    for(i=0;i<10;i++){now=due();check(sctp_send_tick(s,now)==1&&sctp_send_retry(s,0,now),"bounded unanswered retry")}
    check(sctp_send_tick(s,due())==-1&&s["failed"],"unanswered peer fails")
    check(init(0,65536),"idle session")
    s["cwnd"]=16640
    check(sctp_send_start(s,1,0,0)==0&&sctp_send_ack(s,0,65536,g,0,100)==2,"application-limited ACK")
    check(sctp_send_tick(s,1000)==0&&s["cwnd"]==8320&&s["ssthresh"]==16640,"first idle decay")
    check(sctp_send_tick(s,2000)==0&&s["cwnd"]==4160,"second idle decay")
    check(sctp_send_tick(s,1000000000000)==0&&s["cwnd"]==4160,"large idle jump is bounded")
    check(init(0,65536)&&sctp_send_start(s,1,0,0)==0,"post-timeout idle session")
    check(sctp_send_tick(s,1000)==1&&sctp_send_retry(s,0,1000)&&s["cwnd"]==1040,"timeout lowers congestion window")
    check(sctp_send_ack(s,0,65536,g,0,1010)==2&&s["cwnd"]==1040,"retry ACK grants no new congestion credit")
    check(sctp_send_start(s,1,100000,0)==1&&s["cwnd"]==1040,"idle cannot increase a reduced window")
    print "PASS: SCTP T3, bounded retries, congestion restart, responsive probes, Karn and idle decay ("checks" checks)"
}
