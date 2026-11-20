function check(ok,label){checks++;if(!ok){print "FAIL: FORWARD state "label>"/dev/stderr";exit 1}}
function make(cum,    i){
    for(i in p)delete p[i]
    for(i=1;i<=28;i++)p[i]=0
    p[13]=192;be_put(p,15,8,2);be_put(p,17,cum,4)
}
function save(    key){for(key in saved)delete saved[key];for(key in rx)saved[key]=rx[key]}
function same(    key){for(key in saved)if(!(key in rx)||saved[key]!=rx[key])return 0;for(key in rx)if(!(key in saved))return 0;return 1}
function put(tsn,sid,ssn,flags,    b,n){
    b[1]=tsn%256;n=sctp_data(data,5000,5001,101,tsn,sid,ssn,53,b,1)
    data[14]=flags;sctp_checksum(data,n);check(sctp_rx_put(rx,data,13,n)==1,"fixture DATA")
}
BEGIN{
    check(sctp_rx_init(rx,10,4,64),"initialize");rx["pr"]=rx["unordered"]=1
    make(12);save()
    check(pr_rx_packet(rx,p,20,12)==-1&&same(),"bad offset atomic")
    be_put(p,15,7,2);check(pr_rx_packet(rx,p,20,13)==-1&&same(),"short chunk atomic")
    be_put(p,15,9,2);check(pr_rx_packet(rx,p,24,13)==-1&&same(),"unaligned chunk atomic")
    be_put(p,15,12,2);check(pr_rx_packet(rx,p,23,13)==-1&&same(),"truncated stream pair atomic")
    be_put(p,21,4,2);check(pr_rx_packet(rx,p,24,13)==-1&&same(),"stream outside negotiation atomic")
    be_put(p,15,16,2);be_put(p,21,1,2);be_put(p,23,0,2);be_put(p,25,4,2)
    check(pr_rx_packet(rx,p,28,13)==-1&&same(),"valid pair then invalid pair atomic")
    make(9);be_put(p,15,12,2);be_put(p,21,1,2);be_put(p,23,300,2)
    check(pr_rx_packet(rx,p,24,13)==2&&same(),"duplicate cumulative point ignores new stream info")
    make(8);check(pr_rx_packet(rx,p,20,13)==2&&same(),"older cumulative point ignored")
    rx["pr"]=0;save();make(10);check(pr_rx_packet(rx,p,20,13)==-1&&same(),"unnegotiated FORWARD rejected")
    rx["pr"]=1
    # A completed stranded message keeps its pending floor across another forward.
    put(11,0,1,3);make(10);be_put(p,15,12,2);be_put(p,23,2,2)
    check(pr_rx_packet(rx,p,24,13)==1&&rx["next",0]==1&&rx["skip",0]==2,"complete stranded candidate before floor")
    make(12);check(pr_rx_packet(rx,p,20,13)==1&&rx["skip",0]==2,"pending floor preserved without repeated stream entry")
    check(pr_rx_take(rx,0,out)==1&&out["ssn"]==1,"stranded data survives second forward")
    check(!pr_rx_take(rx,0,out)&&rx["next",0]==3&&!(("skip",0) in rx),"floor retired after delivery")
    make(13);be_put(p,15,16,2);be_put(p,23,4,2);be_put(p,27,3,2)
    check(pr_rx_packet(rx,p,28,13)==1&&rx["next",0]==5,"duplicate stream entries choose furthest sequence")
    # Large serial jumps do not loop over skipped TSNs or allocate missing chunks.
    make(2000000000);check(pr_rx_packet(rx,p,20,13)==1&&rx["cum"]==2000000000&&!rx["used"],"large TSN skip bounded by retained state")
    make(2000000001);be_put(p,15,12,2);be_put(p,21,3,2);be_put(p,23,32767,2)
    check(pr_rx_packet(rx,p,24,13)==1&&rx["next",3]==32768,"maximum forward SSN distance")
    check(sctp_rx_init(rx,10,2,64),"partial initialize");rx["pr"]=rx["unordered"]=1
    put(12,0,7,5);make(11)
    check(pr_rx_packet(rx,p,20,13)==1&&!rx["used"]&&rx["cum"]==12,"orphan end with missing earlier begin discarded")
    put(13,0,0,6);make(13)
    check(pr_rx_packet(rx,p,20,13)==2&&rx["used"]==1,"duplicate forward preserves a possible future end")
    make(14);check(pr_rx_packet(rx,p,20,13)==1&&!rx["used"]&&!(("u-head",0) in rx),"later forward expires missing end")
    print "PASS: FORWARD atomic rejection, negotiation, stale controls, pending floors and bounded serial jumps ("checks" checks)"
}
