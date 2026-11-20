function check(ok,label){checks++;if(!ok){print "FAIL: zero-window "label>"/dev/stderr";exit 1}}
BEGIN{
    check(sctp_tx_init(s,4294967295,0,0),"initialize")
    check(!sctp_tx_start(s,4294967295,1,0),"ordinary DATA blocked")
    check(!sctp_tx_start(s,4294967295,1,0,2),"invalid probe flag")
    check(sctp_tx_start(s,4294967295,1,1000,1)&&s["window"]==0&&s["probe"],"one explicit probe without negative credit")
    check(!sctp_tx_start(s,0,1,1001,1),"no second probe in flight")
    for(i=1;i<=15;i++){
        now=s["due"]
        check(sctp_tx_tick(s,now)==1,"backed-off probe "i)
        check(sctp_tx_ack(s,4294967294,0,now+1)==1&&s["active"]&&!s["retries"],"responsive closed receiver "i)
    }
    check(s["rto"]==60000&&!s["failed"],"responsive peer can remain closed")
    check(sctp_tx_ack(s,4294967295,100,now+2)==2&&!s["active"]&&!s["probe"],"probe acknowledged")
    check(!("srtt" in s),"responsive probing still obeys Karn after retransmission")
    check(!sctp_tx_start(s,0,1,now+3,1),"probe flag requires a closed window")
    check(sctp_tx_start(s,0,1,now+3),"normal DATA resumes across wrap")
    check(sctp_tx_init(s,1,0,0)&&sctp_tx_start(s,1,1,1000,1),"unresponsive peer session")
    for(i=0;i<10;i++)check(sctp_tx_tick(s,s["due"])==1,"unanswered probe retry")
    check(sctp_tx_tick(s,s["due"])==-1&&s["failed"],"unanswered probe remains bounded")
    check(sctp_tx_init(s,1,0,0)&&sctp_tx_start(s,1,1,1000,1),"window update session")
    check(sctp_tx_ack(s,0,100,1001)==1&&!s["probe"]&&s["active"]&&s["window"]==99,"open window changes outstanding probe to ordinary DATA")
    print "PASS: explicit zero-window probes, backoff, responsive-peer errors and resumed credit ("checks" checks)"
}
