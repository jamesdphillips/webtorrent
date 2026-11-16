function check(ok,why) {
    if (!ok) { print "FAIL: " why > "/dev/stderr"; exit 1 }
}
{
    for (i=1; i<=NF; i++) {
        value=0
        for (j=1; j<=2; j++) value=value*16+index("0123456789abcdef",substr($i,j,1))-1
        p[++n]=value
    }
}
END {
    check(n==96 && sctp_valid(p,n,16909060),"captured Safari INIT-ACK")
    size=sctp_cookie_echo(p,n,16909060,r)
    check(size==64 && r[13]==10 && sctp_valid(r,size,1988703384),"COOKIE-ECHO")
    for (i=0; i<48; i++) check(r[17+i]==p[37+i],"opaque cookie unchanged")
    check(!sctp_cookie_echo(p,n,1,r),"wrong local tag")
    p[9]=xor32(p[9],1)
    check(!sctp_cookie_echo(p,n,16909060,r),"bad checksum")
    p[9]=xor32(p[9],1)
    p[35]=255; sctp_checksum(p,n)
    check(!sctp_cookie_echo(p,n,16909060,r),"cookie overrun")
    p[35]=0; be_put(p,33,6,2); sctp_checksum(p,n)
    check(!sctp_cookie_echo(p,n,16909060,r),"missing state cookie")
    be_put(p,33,7,2); be_put(p,85,7,2); sctp_checksum(p,n)
    check(!sctp_cookie_echo(p,n,16909060,r),"duplicate state cookie")
    data[1]=0; data[2]=255; data[3]=10; data[4]=13
    size=sctp_data(r,5000,5000,1,4294967295,0,0,53,data,4)
    check(size==32 && sctp_valid(r,size,1),"whole binary DATA")
    check(r[14]==3 && be_get(r,17,4)==4294967295 && be_get(r,25,4)==53,"DATA fields")
    size=sctp_data(r,5000,5000,1,0,1,1,53,data,1)
    check(size==32 && be_get(r,15,2)==17 && r[30]==0 && r[31]==0 && r[32]==0,"DATA padding")
    check(!sctp_data(r,5000,5000,1,0,0.5,0,53,data,1),"fractional stream")
    check(!sctp_data(r,5000,5000,1,0,0,0,53,data,4069),"large DATA")
    size=sctp_sack(r,5000,5000,1,4294967295,65536)
    check(size==28 && r[13]==3 && sctp_valid(r,size,1),"cumulative SACK")
    check(be_get(r,17,4)==4294967295 && be_get(r,21,4)==65536,"SACK fields")
    check(!sctp_sack(r,5000,5000,1,0,-1),"negative receive window")
}
