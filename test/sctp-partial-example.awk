function check(ok,label){checks++;if(!ok){print "FAIL: partial example "label>"/dev/stderr";exit 1}}
function data_packet(slot,flags,byte,size,    b,i,n){
    for(i=1;i<=size;i++)b[i]=byte+i-1
    n=sctp_data(packet,5001,5000,102,tx[slot,"tsn"],0,tx["m",tx[slot,"message"],"seq"],53,b,size)
    packet[14]=flags;sctp_checksum(packet,n);check(sctp_valid(packet,n,102),"DATA wire CRC")
    return n
}
function ack(now,    n){n=sctp_rx_sack(rx,reply,5000,5001,101,1200);check(sctp_valid(reply,n,101),"SACK wire CRC");return sctp_send_packet(tx,reply,n,13,now)}
BEGIN{
    check(pr_send_init(tx,4294967294,65536,0)&&sctp_rx_init(rx,4294967294,2,65536),"initialize")
    rx["pr"]=rx["unordered"]=1;rx["next",0]=65535
    check(pr_send_queue(tx,0,2,100,0)&&pr_send_queue(tx,1,0,0,0),"queue expiring and reliable messages")
    slot=pr_send_start(tx,0,1,0,0,0,65535,1,0);check(slot>=0,"begin fragmented message")
    n=data_packet(slot,2,10,1);check(sctp_rx_put(rx,packet,13,n)==1&&!pr_rx_take(rx,0,out),"peer retains incomplete prefix")
    check(ack(10)==2&&!tx["count"]&&!tx["m",0,"issued"]&&rx["used"]==1,"all transmitted prefix bytes cumulatively acknowledged")
    check(pr_send_expire(tx,100)==1&&tx["count"]==1&&tx["flight"]==0&&tx["m",0,"cancelled"],"expired unfinished message reserves terminal marker")
    check(tx[tx["head"],"virtual"]&&tx[tx["head"],"tsn"]==4294967295,"skipped terminal TSN across wrap")
    cwnd=tx["cwnd"];n=pr_send_emit(tx,forward,5001,5000,102,100,1200)
    check(n==24&&sctp_valid(forward,n,102)&&be_get(forward,17,4)==4294967295&&be_get(forward,21,2)==0&&be_get(forward,23,2)==65535,"FORWARD wire stream/sequence")
    for(i=1;i<=n;i++)lost[i]=forward[i]
    check(tx["due"]==1100&&tx["cwnd"]==cwnd&&!tx["flight"],"control starts T3 without DATA credit")
    check(pr_send_tick(tx,1100)==1&&tx["rto"]==2000&&tx["timeouts"]==1,"lost FORWARD backs off")
    n=pr_send_emit(tx,forward,5001,5000,102,1100,1200)
    check(n==24&&tx["due"]==3100&&!tx["retransmissions"],"retry FORWARD without retransmitting expired DATA")
    for(i=1;i<=n;i++)check(forward[i]==lost[i],"unchanged FORWARD retry")
    check(pr_rx_packet(rx,forward,n,13)==1&&!rx["used"]&&rx["next",0]==0,"peer discards prefix and advances stream")
    check(ack(1110)==2&&!tx["count"]&&!tx["due"]&&!tx["errors"]&&!("forward" in tx),"cumulative skip ACK drains timer")
    check(pr_send_close(tx,0),"expired message metadata released")
    slot=pr_send_start(tx,1,2,1111,0,0,0,1,1);check(slot>=0&&tx[slot,"tsn"]==0,"later reliable message starts after skipped TSN")
    n=data_packet(slot,3,20,2);check(sctp_rx_put(rx,packet,13,n)==1&&pr_rx_take(rx,0,out)==2&&out[1]==20&&out[2]==21&&out["ssn"]==0,"later reliable bytes delivered")
    check(ack(1112)==2&&pr_send_close(tx,1)&&!tx["messages"]&&!tx["count"]&&!rx["used"],"all messages and receive storage drain")
    print "PASS: timed acknowledged-prefix abandonment, skipped terminal TSN, lost FORWARD retry and later reliable delivery ("checks" checks)"
}
