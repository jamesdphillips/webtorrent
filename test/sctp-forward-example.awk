function check(ok,label){checks++;if(!ok){print "FAIL: FORWARD TSN "label>"/dev/stderr";exit 1}}
function put(tsn,sid,ssn,flags,byte,expected,    b,n){
    b[1]=byte;n=sctp_data(p,5000,5001,101,tsn,sid,ssn,53,b,1)
    p[14]=flags;sctp_checksum(p,n);check(sctp_valid(p,n,101),"wire DATA CRC")
    check(sctp_rx_put(rx,p,13,n)==expected,"DATA receipt")
}
function forward(cum,sid,ssn,    i,n){
    n=(sid<0?20:24);for(i=1;i<=n;i++)p[i]=0
    be_put(p,1,5000,2);be_put(p,3,5001,2);be_put(p,5,101,4)
    p[13]=192;be_put(p,15,n-12,2);be_put(p,17,cum,4)
    if(sid>=0){be_put(p,21,sid,2);be_put(p,23,ssn,2)}
    sctp_checksum(p,n);check(sctp_valid(p,n,101),"wire FORWARD CRC")
    return pr_rx_packet(rx,p,n,13)
}
function take(sid,size,ssn,byte){
    check(pr_rx_take(rx,sid,out)==size,"ordered message length")
    if(size)check(out["ssn"]==ssn&&out[1]==byte,"stranded message identity")
}
BEGIN{
    check(sctp_rx_init(rx,100,2,64),"initialize");rx["pr"]=rx["unordered"]=1
    put(100,0,0,3,10,1);put(102,0,2,3,12,1)
    put(103,0,3,2,13,1);put(105,0,3,1,15,1);put(106,0,4,3,16,1)
    check(rx["cum"]==100&&rx["used"]==5,"held ordered and partial messages")
    check(forward(104,0,3)==1&&rx["cum"]==106&&rx["used"]==3,"skip gap, purge whole partial message, advance through received TSNs")
    take(0,1,0,10);take(0,1,2,12);take(0,1,4,16)
    check(rx["next",0]==5&&!rx["used"]&&!(("skip",0) in rx),"stranded complete messages delivered before missing sequences skipped")
    put(105,0,3,1,15,2)
    check(forward(104,0,60000)==2&&rx["next",0]==5,"stale forward cannot alter stream state")
    put(107,0,900,6,17,1);put(109,0,700,5,19,1);put(110,0,0,7,20,1)
    check(forward(108,-1,0)==1&&rx["cum"]==110&&rx["used"]==1,"unordered partial discarded across skipped hole")
    check(sctp_rx_take_unordered(rx,0,out)==1&&out[1]==20&&!rx["used"],"complete unordered survivor delivered")
    check(!(("u-head",0) in rx)&&rx["next",0]==5,"unordered indexes retired without SSN update")
    check(forward(111,1,0)==1&&rx["next",1]==1,"missing stream sequence advances without buffered data")
    put(112,1,1,3,22,1);take(1,1,1,22)
    n=sctp_rx_sack(rx,sack,5001,5000,102,1200)
    check(sctp_valid(sack,n,102)&&be_get(sack,17,4)==112&&be_get(sack,21,4)==64,"SACK covers skipped/delivered data with restored credit")
    check(sctp_rx_init(rx,4294967294,2,64),"wrap initialize");rx["pr"]=1;rx["next",0]=65535
    put(4294967294,0,65535,3,1,1)
    check(forward(0,0,0)==1&&rx["cum"]==0,"forward TSN wraps")
    take(0,1,65535,1);take(0,0,0,0)
    check(rx["next",0]==1,"stream skip wraps")
    put(1,0,1,3,2,1);take(0,1,1,2)
    print "PASS: FORWARD TSN wire skip, stranded delivery, partial discard, unordered survivors and TSN/SSN wrap ("checks" checks)"
}
