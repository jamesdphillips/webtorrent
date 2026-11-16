# INIT-ACK to COOKIE-ECHO, RFC 9260. No association timer/state machine yet.
function sctp_cookie_echo(p,n,tag,r,    len,end,at,size,cookie,i,total,peer_tag) {
    if (!sctp_valid(p,n,tag) || p[13]!=2) return 0
    len=be_get(p,15,2); end=12+len; peer_tag=be_get(p,17,4)
    if (len<20 || n!=12+int((len+3)/4)*4 || !peer_tag) return 0
    if (!be_get(p,25,2) || !be_get(p,27,2)) return 0
    at=33; cookie=0
    while (at<=end) {
        if (at+3>end) return 0
        size=be_get(p,at+2,2)
        if (size<4 || at+size-1>end) return 0
        if (be_get(p,at,2)==7) {
            if (cookie || size==4) return 0
            cookie=at; len=size
        }
        at+=int((size+3)/4)*4
    }
    if (!cookie) return 0
    total=12+int((len+3)/4)*4
    for (i=1; i<=total; i++) r[i]=0
    be_put(r,1,be_get(p,3,2),2); be_put(r,3,be_get(p,1,2),2)
    be_put(r,5,peer_tag,4); r[13]=10; be_put(r,15,len,2)
    for (i=4; i<len; i++) r[13+i]=p[cookie+i]
    sctp_checksum(r,total)
    return total
}
