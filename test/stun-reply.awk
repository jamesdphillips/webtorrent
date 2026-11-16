function check(ok,why) {
    if (!ok) { print "FAIL: " why > "/dev/stderr"; exit 1 }
}
{ for (i=1; i<=NF; i++) b[++n]=$i }
END {
    check(n==64 && stun_layout(b,n,a),"Binding response layout")
    check(be_get(b,1,2)==257 && stun_fingerprint(b,n,a),"success and CRC")
    id=""; for (i=9; i<=20; i++) id=id sprintf("%02x",b[i])
    check(id=="b7e7a701bc34d686fa87dfae","request transaction ID")
    check(stun_mapped(b,a,address)==32853 && address[0]==1,"peer port and family")
    check(address[1]==192 && address[2]==0 && address[3]==2 && address[4]==1,"peer IPv4")
    for (i=a[8]+4; i<a[8]+24; i++) printf "%c",b[i] > expected
    close(expected)
    stun_hmac_input(b,n,a)
}
