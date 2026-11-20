function check(ok,label){checks++;if(!ok){print "FAIL: unordered "label>"/dev/stderr";exit 1}}
function put(tsn,sid,ssn,flags,byte,size,expected,    i,n,b){
    for(i=1;i<=size;i++)b[i]=(byte+i-1)%256
    n=sctp_data(p,5000,5001,101,tsn,sid,ssn,53,b,size)
    check(n>0,"encode DATA");p[14]=flags;sctp_checksum(p,n)
    check(sctp_valid(p,n,101),"wire CRC")
    check(sctp_rx_put(rx,p,13,n)==expected,"receipt "tsn)
}
function take(size,byte,    i,n){
    n=sctp_rx_take_unordered(rx,0,out);check(n==size,"message size")
    if(size){
        check(out["unordered"]==1&&out["stream"]==0&&out["ppid"]==53,"message mode")
        for(i=1;i<=n;i++)check(out[i]==(byte+i-1)%256,"exact byte "i)
    }
}
BEGIN{
    check(sctp_rx_init(rx,4294967294,2,65536),"initialize");rx["unordered"]=1
    put(4294967295,0,59999,7,90,4,1);take(4,90)
    check(rx["cum"]==4294967293&&rx["used"]==0,"deliver before missing TSN")
    n=sctp_rx_sack(rx,sack,5001,5000,102,1200)
    check(n==32&&be_get(sack,17,4)==4294967293&&be_get(sack,29,2)==2&&be_get(sack,31,2)==2,"delivered gap stays acknowledged")
    put(4294967294,0,0,3,42,1,1)
    check(sctp_rx_take(rx,0,out)==1&&out[1]==42,"ordered DCEP-position message unaffected")
    check(rx["cum"]==4294967295&&rx["next",0]==1,"ordered SSN advances alone")
    put(0,0,0,7,60,1,1);put(1,0,0,7,70,1,1)
    take(1,70);take(1,60)
    check(rx["used"]==0&&!(("u-head",0) in rx)&&rx["next",0]==1,"same unordered SSN, separate identities")
    # Reversed fragments cross a TSN gap; SSNs differ and are ignored.
    put(5,0,99,5,12,1,1);put(4,0,88,4,11,1,1);take(0,0)
    put(3,0,77,6,10,1,1);take(3,10)
    check(rx["cum"]==1&&rx["used"]==0,"fragmented gap delivery releases only bytes")
    put(2,1,0,3,30,1,1)
    check(rx["cum"]==5,"late gap closes through delivered fragments")
    put(3,0,77,6,10,1,2);take(0,0)
    check(sctp_rx_take(rx,1,out)==1&&out[1]==30,"other ordered stream survives")
    # A later complete unordered message bypasses an incomplete predecessor.
    put(6,0,0,6,20,1,1);put(8,0,0,7,40,1,1);take(1,40);take(0,0)
    put(7,0,0,5,21,1,1);take(2,20)
    check(rx["next",0]==1&&rx["used"]==0,"no unordered SSN consumption")
    print "PASS: unordered wire fragments, ignored SSNs, TSN wrap/gaps, duplicates and mixed ordered streams ("checks" checks)"
}
