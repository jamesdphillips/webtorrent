function check(ok,label){checks++;if(!ok){print "FAIL: window example "label>"/dev/stderr";exit 1}}
function packet(slot,    b,i,n,offset,bits){
    offset=(sctp_send_delta(tx[slot,"tsn"],first))*1024
    for(i=1;i<=1024;i++)b[i]=(offset+i-1)%256
    n=sctp_data(p,5001,5000,102,tx[slot,"tsn"],0,0,53,b,1024)
    bits=(offset==0?2:0)+(offset==4096?1:0);p[14]=bits;sctp_checksum(p,n)
    return n
}
function receive(n,    size,result){
    check(sctp_valid(p,n,102),"actual DATA checksum")
    check(sctp_rx_put(rx,p,13,n)>0,"receiver caches DATA")
    size=sctp_rx_sack(rx,sack,5000,5001,101,1200)
    check(size&&sctp_valid(sack,size,101),"actual gap SACK checksum")
    result=sctp_send_packet(tx,sack,size,13,now)
    check(result>0,"sender processes wire SACK")
}
BEGIN{
    first=4294967294;now=0
    check(sctp_send_init(tx,first,65536,now),"sender initialization")
    check(sctp_rx_init(rx,first,2,65536),"receiver initialization")
    for(i=0;i<4;i++){
        slot=sctp_send_start(tx,1024,now,0);check(slot==i,"four packets before any ACK")
        n=packet(slot);if(i==0)for(j=1;j<=n;j++)lost[j]=p[j]
    }
    check(tx["flight"]==4160&&tx["count"]==4&&sctp_send_start(tx,1024,now,0)==-1,"initial congestion window")
    for(i=1;i<=3;i++){now+=100;n=packet(i);receive(n)}
    check(tx[0,"marked"]&&tx["fast-events"]==1&&tx["fast-chunks"]==1,"three distinct gap reports trigger fast recovery")
    check(tx["count"]==4&&tx["ack"]==4294967293,"gap ACKs retain bytes until cumulative ACK")
    check(sctp_send_retry_slot(tx)==0&&sctp_send_retry(tx,0,now),"retry lost packet before fresh data")
    n=packet(0);for(i=1;i<=n;i++)check(p[i]==lost[i],"immutable retransmission byte "i)
    now+=100;receive(n)
    check(tx["count"]==0&&tx["ack"]==1&&!tx["recovery"]&&!tx["flight"],"cumulative ACK releases wrapped window")
    check(sctp_rx_take(rx,0,message)==0,"message incomplete before final fragment")
    slot=sctp_send_start(tx,1024,now,0);check(slot==4,"send final fragment")
    n=packet(slot);now+=100;receive(n)
    size=sctp_rx_take(rx,0,message);check(size==5120,"complete reassembly")
    for(i=1;i<=size;i++)check(message[i]==(i-1)%256,"payload byte "i)
    check(!tx["count"]&&!tx["flight"]&&!rx["used"],"sender and receiver release storage")
    print "PASS: four-packet SCTP window, dropped first fragment, wire gap SACKs, fast recovery, TSN wrap and 5120 exact bytes ("checks" checks)"
}
