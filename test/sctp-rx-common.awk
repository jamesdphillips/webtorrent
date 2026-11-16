function check(ok,why) {
    if (!ok) { print "FAIL: " why > "/dev/stderr"; exit 1 }
}
function receive(s,t,sid,seq,flags,byte,count,    p,data,i,n) {
    for (i=1; i<=count; i++) data[i]=byte
    n=sctp_data(p,5000,5000,1,t,sid,seq,53,data,count)
    check(n>0,"make wire DATA")
    p[14]=flags; sctp_checksum(p,n)
    check(sctp_valid(p,n,1),"wire CRC and tag")
    return sctp_rx_put(s,p,13,n)
}
