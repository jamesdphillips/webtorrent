function check(ok,label){checks++;if(!ok){print "FAIL: FORWARD buffer "label>"/dev/stderr";exit 1}}
BEGIN{
    check(sctp_rx_init(rx,1,2,65536),"initialize full receive cache");rx["pr"]=rx["unordered"]=1
    for(i=1;i<=1024;i++)b[i]=(i-1)%256
    for(tsn=1;tsn<=64;tsn++){
        if(tsn==32)continue
        n=sctp_data(p,5000,5001,101,tsn,0,tsn%7,53,b,1024)
        p[14]=(tsn==1?6:(tsn==64?5:4));sctp_checksum(p,n)
        check(sctp_valid(p,n,101)&&sctp_rx_put(rx,p,13,n)==1,"fragment wire receipt")
    }
    check(rx["used"]==64512&&rx["cum"]==31,"64 KiB message missing middle fragment")
    n=sctp_data(p,5000,5001,101,65,1,0,53,b,1)
    check(sctp_rx_put(rx,p,13,n)==1&&rx["used"]==64513,"complete other-stream survivor")
    for(i in p)delete p[i]
    for(i=1;i<=20;i++)p[i]=0
    be_put(p,1,5000,2);be_put(p,3,5001,2);be_put(p,5,101,4)
    p[13]=192;be_put(p,15,8,2);be_put(p,17,32,4);sctp_checksum(p,20)
    check(sctp_valid(p,20,101)&&pr_rx_packet(rx,p,20,13)==1,"real forward frame")
    check(rx["used"]==1&&rx["cum"]==65&&rx["high"]==65,"all abandoned fragments purged, receipt point advances")
    check(!(("u-head",0) in rx)&&!(("b",1,1) in rx)&&!(("b",64,1024) in rx),"no payload/index remnants")
    check(pr_rx_take(rx,1,out)==1&&out[1]==0&&!rx["used"],"complete survivor delivered")
    n=sctp_rx_sack(rx,sack,5001,5000,102,1200)
    check(sctp_valid(sack,n,102)&&be_get(sack,17,4)==65&&be_get(sack,21,4)==65536&&be_get(sack,25,2)==0,"wire SACK credit/gaps after skip")
    check(pr_rx_packet(rx,p,20,13)==2,"duplicate forward stays acknowledged")
    print "PASS: FORWARD full-cache fragmented discard, surviving stream, exact credit and wire SACK ("checks" checks)"
}
