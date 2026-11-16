function check(ok,why) {
    if (!ok) { print "FAIL: " why > "/dev/stderr"; exit 1 }
}
{
    id=$1; n=NF-1
    for (i=1; i<=n; i++) b[i]=$(i+1)
    check(stun_layout(b,n,a),"RFC layout " id)
    check(stun_fingerprint(b,n,a),"RFC fingerprint " id)
    mac=a[8]
    # Redirect the function's binary stdout in the shell; one vector per run.
    check(stun_hmac_input(b,n,a),"HMAC input")
    path=work "/expected." id
    for (i=mac+4; i<mac+24; i++) printf "%c",b[i] > path
    close(path)
    path=work "/unadjusted." id
    for (i=1; i<mac; i++) printf "%c",b[i] > path
    close(path)
    port=stun_mapped(b,a,address); hex=""
    for (i=1; i<=(id==3 ? 16 : 4); i++) hex=hex sprintf("%02x",address[i])
    if (id==1) check(port==-1,"request has no mapped address")
    else check(port==32853 && hex==(id==2 ? "c0000201" : "20010db8123456780011223344556677"),"mapped address " id)
    b[1]+=64; check(!stun_layout(b,n,a),"top bits"); b[1]-=64
    b[8]++; check(!stun_layout(b,n,a),"magic cookie"); b[8]--
    b[4]+=4; check(!stun_layout(b,n,a),"message size"); b[4]-=4
    b[n]+=0.5; check(!stun_layout(b,n,a),"fractional byte"); b[n]-=0.5
    check(!stun_layout(b,n-1,a),"truncated message")
    check(stun_layout(b,n,a),"restore vector")
    b[n]=xor32(b[n],1)
    check(!stun_fingerprint(b,n,a),"changed fingerprint")
    b[n]=xor32(b[n],1)
    b[mac+3]--
    check(!stun_layout(b,n,a),"integrity length")
    b[mac+3]++
    check(stun_layout(b,n,a),"restore integrity")
    for (i=1; i<=n-8; i++) extra[i]=b[i]
    for (i=0; i<24; i++) extra[n-7+i]=b[mac+i]
    for (i=0; i<8; i++) extra[n+17+i]=b[n-7+i]
    be_put(extra,3,n+4,2)
    check(!stun_layout(extra,n+24,a),"duplicate integrity")
    be_put(extra,n-7,6,2)
    check(stun_layout(extra,n+24,a),"layout with unprotected attribute")
    check(id==1 ? a[6]<mac : !(6 in a),"ignore attribute after integrity")
    b[n-4]=3
    check(!stun_layout(b,n,a),"fingerprint length")
    b[n-4]=4
    b[24]=255; check(!stun_layout(b,n,a),"attribute overrun")
}
