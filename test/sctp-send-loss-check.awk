function check(ok,label){checks++;if(!ok){print "FAIL: send loss "label>"/dev/stderr";exit 1}}
function init(    key){for(key in g)delete g[key];return sctp_send_init(s,100,65536,0)}
function range(last){g[1,"start"]=2;g[1,"end"]=last}
BEGIN{
    check(init(),"fast recovery session");s["cwnd"]=8320
    for(i=0;i<8;i++)check(sctp_send_start(s,1024,0,0)==i,"eight outstanding packets")
    for(i=2;i<=4;i++){range(i);check(sctp_send_ack(s,99,65536,g,1,i*100)==1,"distinct new gap ACK")}
    check(s["recovery"]&&s["fast-events"]==1&&s["cwnd"]==4680&&s[0,"marked"],"single initial fast reduction")
    check(sctp_send_retry(s,0,400)&&!s["fast-allow"],"first fast retry")
    range(4);g[2,"start"]=6
    for(i=6;i<=8;i++){g[2,"end"]=i;check(sctp_send_ack(s,99,65536,g,2,i*100)==1,"second missing range")}
    check(s[4,"marked"]&&s["fast-chunks"]==2&&s["fast-events"]==1&&s["cwnd"]==4680&&!s["fast-allow"],"no repeated recovery cut or burst exemption")
    check(sctp_send_retry(s,4,800),"second retry follows current window")
    check(sctp_send_ack(s,99,65536,g,2,801)==1&&!s["marked"]&&s["fast-chunks"]==2,"duplicate gaps cannot repeat fast retry")
    check(sctp_send_ack(s,107,65536,g,0,900)==2&&!s["count"]&&!s["recovery"],"exit at recovery endpoint")
    check(init(),"avoidance session");s["ssthresh"]=2080
    for(i=0;i<4;i++)check(sctp_send_start(s,1024,0,0)==i,"fill avoidance window")
    check(sctp_send_ack(s,101,65536,g,0,100)==2&&s["cwnd"]==4160&&s["partial"]==2080,"partial bytes")
    check(sctp_send_start(s,1024,100,0)==4&&sctp_send_start(s,1024,100,0)==5,"refill utilized window")
    check(sctp_send_ack(s,103,65536,g,0,200)==2&&s["cwnd"]==5200&&!s["partial"],"at most one PMDCS growth per acknowledged window")
    for(i=0;i<4;i++)check(sctp_send_ack(s,103,65536,g,0,201+i)==1&&s["cwnd"]==5200,"ACK splitting gives no growth")
    check(init()&&sctp_send_start(s,1,0,0)==0,"packet validation session")
    n=sctp_sack(p,5000,5001,101,99,65536)
    be_put(p,27,1,2);be_put(p,29,101,4);be_put(p,15,20,2);sctp_checksum(p,32)
    check(sctp_valid(p,32,101)&&sctp_send_packet(s,p,32,13,1)==-2&&s["violation"]=="unsent","unsent duplicate TSN requires abort")
    check(init()&&sctp_send_start(s,1,0,0)==0,"malformed wire session")
    n=sctp_sack(p,5000,5001,101,99,65536);be_put(p,25,1,2);sctp_checksum(p,n)
    check(sctp_send_packet(s,p,n,13,1)==0&&!s["failed"]&&s["clock"]==0&&s["count"]==1,"wire gap count must match chunk length")
    print "PASS: multiple missing ranges, one fast recovery cut, congestion avoidance and wire SACK validation ("checks" checks)"
}
