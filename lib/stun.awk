# STUN wire codec, RFC 8489. Layout and fingerprint checks do not authenticate.
# Load lib/bytes.awk first. Callers must verify the HMAC before using attributes.
function stun_layout(b,n,attrs,    i,at,len,type,after_mac) {
    for (i in attrs) delete attrs[i]
    if (n<20 || n>65552 || n%4) return 0
    for (i=1; i<=n; i++)
        if (!(i in b) || b[i]<0 || b[i]>255 || b[i]!=int(b[i])) return 0
    if (b[1]>=64 || be_get(b,3,2)!=n-20 || be_get(b,5,4)!=554869826) return 0
    at=21; after_mac=0
    while (at<=n) {
        if (at+3>n) return 0
        type=be_get(b,at,2); len=be_get(b,at+2,2)
        if (at+4+int((len+3)/4)*4>n+1) return 0
        if (type==8) {
            if (len!=20 || after_mac) return 0
            after_mac=1; attrs[type]=at
        } else if (type==32808) {
            if (len!=4 || at+7!=n) return 0
            attrs[type]=at
        } else if (!after_mac && !(type in attrs)) attrs[type]=at
        at+=4+int((len+3)/4)*4
    }
    return at==n+1
}
function stun_fingerprint(b,n,attrs,    at) {
    at=attrs[32808]
    return at && be_get(b,at+4,4)==xor32(crc32(b,at-1,3988292384,0),1398035790)
}
function stun_hmac_input(b,n,attrs,    at,old,i) {
    at=attrs[8]
    if (!at) return 0
    old=be_get(b,3,2)
    be_put(b,3,at+3,2)
    for (i=1; i<at; i++) printf "%c",b[i]
    be_put(b,3,old,2)
    return 1
}
# Decode XOR-MAPPED-ADDRESS; return port or -1, put family in address[0].
function stun_mapped(b,attrs,address,    at,len,family,i) {
    for (i in address) delete address[i]
    at=attrs[32]
    if (!at) return -1
    len=be_get(b,at+2,2); family=b[at+5]
    if (b[at+4]!=0 || (family!=1 && family!=2) || len!=(family==1 ? 8 : 20)) return -1
    address[0]=family
    for (i=1; i<=len-4; i++) address[i]=xor32(b[at+7+i],b[i+4])
    return xor32(be_get(b,at+6,2),8466)
}
# Minimal IPv4 Binding success response; authenticate the request before use.
# Caller fills the 20-byte HMAC at 37, then the final CRC at 61.
function stun_binding_reply(b,ip,port,r,    i,parts) {
    if (be_get(b,1,2)!=1 || split(ip,parts,".")!=4 || port !~ /^[0-9]+$/ || port<1 || port>65535) return 0
    for (i=1; i<=4; i++)
        if (parts[i] !~ /^[0-9]+$/ || parts[i]>255) return 0
    for (i=1; i<=64; i++) r[i]=0
    for (i=5; i<=20; i++) r[i]=b[i]
    r[1]=1; r[2]=1; be_put(r,3,44,2)
    be_put(r,21,32,2); be_put(r,23,8,2); r[26]=1
    be_put(r,27,xor32(port,8466),2)
    for (i=1; i<=4; i++) r[28+i]=xor32(parts[i],b[i+4])
    be_put(r,33,8,2); be_put(r,35,20,2)
    be_put(r,57,32808,2); be_put(r,59,4,2)
    return 64
}
