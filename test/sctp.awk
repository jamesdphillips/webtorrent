function check(ok,why) {
    if (!ok) { print "FAIL: " why > "/dev/stderr"; exit 1 }
}
BEGIN {
    # CRC32C vectors from RFC 3720 B.4, independent of our packet encoder.
    for (i=1; i<=32; i++) b[i]=0
    check(sprintf("%08x",crc32c(b,32,0))=="8a9136aa","zero vector")
    for (i=1; i<=32; i++) b[i]=255
    check(sprintf("%08x",crc32c(b,32,0))=="62a8ab43","ones vector")
    for (i=1; i<=32; i++) b[i]=i-1
    check(sprintf("%08x",crc32c(b,32,0))=="46dd794e","ascending vector")
    for (i=1; i<=32; i++) b[i]=32-i
    check(sprintf("%08x",crc32c(b,32,0))=="113fdb5c","descending vector")
    n=sctp_init(b,5000,5000,16909060,4294967295)
    check(n==32 && sctp_valid(b,n,0)==1,"INIT packet")
    check(be_get(b,17,4)==16909060 && be_get(b,29,4)==4294967295,"network byte order")
    check(b[13]==1 && be_get(b,15,2)==20,"INIT chunk")
    check(!sctp_valid(b,n,123),"reject wrong tag")
    b[20]++
    check(!sctp_valid(b,n,0),"reject changed byte")
    sctp_checksum(b,n)
    check(sctp_valid(b,n,0),"new checksum")
    be_put(b,15,3,2); sctp_checksum(b,n)
    check(!sctp_valid(b,n,0),"reject short chunk")
    be_put(b,15,40,2); sctp_checksum(b,n)
    check(!sctp_valid(b,n,0),"reject long chunk")
    check(!sctp_init(b,0,5000,1,1),"reject invalid port")
    check(!sctp_init(b,5000,5000,0,1),"reject zero initiate tag")
    check(!sctp_init(b,5000,5000,1,-1),"reject negative TSN")
    check(!sctp_init(b,5000.5,5000,1,1),"reject fractional port")
    b[1]=0; b[2]=255; b[3]=10; b[4]=13
    check(dtls_emit(b,4),"emit binary datagram")
}
