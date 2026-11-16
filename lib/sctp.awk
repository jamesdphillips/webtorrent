# SCTP byte codec, RFC 9260. No association state or retransmission logic yet.
function xor32(a,b,    bit,value) {
    bit=1; value=0
    while (a || b) {
        if (a%2 != b%2) value+=bit
        a=int(a/2); b=int(b/2); bit*=2
    }
    return value
}
function crc32c(bytes,n,zero_checksum,    crc,i,j,byte) {
    crc=4294967295
    for (i=1; i<=n; i++) {
        byte=(zero_checksum && i>=9 && i<=12) ? 0 : bytes[i]
        crc=xor32(crc,byte)
        for (j=0; j<8; j++)
            crc=(crc%2) ? xor32(int(crc/2),2197175160) : int(crc/2)
    }
    return 4294967295-crc
}
function be_put(bytes,at,value,width,    i) {
    for (i=width-1; i>=0; i--) {
        bytes[at+i]=value%256; value=int(value/256)
    }
}
function be_get(bytes,at,width,    i,value) {
    value=0
    for (i=0; i<width; i++) value=value*256+bytes[at+i]
    return value
}
function sctp_checksum(bytes,n,    crc,i) {
    crc=crc32c(bytes,n,1)
    for (i=9; i<=12; i++) { bytes[i]=crc%256; crc=int(crc/256) }
}
function sctp_valid(bytes,n,tag,    i,crc,at,len,count) {
    if (n<16 || n>65535 || n%4) return 0
    for (i=1; i<=n; i++)
        if (!(i in bytes) || bytes[i]<0 || bytes[i]>255 || bytes[i]!=int(bytes[i])) return 0
    if (tag>=0 && be_get(bytes,5,4)!=tag) return 0
    crc=0
    for (i=12; i>=9; i--) crc=crc*256+bytes[i]
    if (crc!=crc32c(bytes,n,1)) return 0
    at=13; count=0
    while (at<=n) {
        len=be_get(bytes,at+2,2)
        if (len<4 || at+len-1>n) return 0
        at+=int((len+3)/4)*4; count++
    }
    return (at==n+1) ? count : 0
}
function sctp_init(bytes,source,dest,tag,tsn,    i) {
    if (source<1 || source>65535 || dest<1 || dest>65535 || tag<1 || tag>4294967295) return 0
    if (source!=int(source) || dest!=int(dest) || tag!=int(tag) || tsn!=int(tsn) || tsn<0 || tsn>4294967295) return 0
    for (i=1; i<=32; i++) bytes[i]=0
    be_put(bytes,1,source,2); be_put(bytes,3,dest,2)
    bytes[13]=1; be_put(bytes,15,20,2)
    be_put(bytes,17,tag,4); be_put(bytes,21,65536,4)
    be_put(bytes,25,64,2); be_put(bytes,27,64,2)
    be_put(bytes,29,tsn,4); sctp_checksum(bytes,32)
    return 32
}
function dtls_emit(bytes,n,    i,value) {
    if (n<1 || n>4096) return 0
    value=n
    for (i=0; i<4; i++) { printf "%c",value%256; value=int(value/256) }
    for (i=1; i<=n; i++) printf "%c",bytes[i]
    return 1
}
