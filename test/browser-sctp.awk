# One-shot cookie, DATA, and reply checks for the negotiated browser probe.
{ for (i=1; i<=NF; i++) raw[++count]=$i }
END {
    at=1
    while (at+3<=count) {
        n=raw[at]+256*raw[at+1]+65536*raw[at+2]+16777216*raw[at+3]
        if (n<16 || at+3+n>count) exit
        for (i=1; i<=n; i++) p[i]=raw[at+3+i]
        if (!sctp_valid(p,n,-1)) exit 1
        size=sctp_cookie_echo(p,n,16909060,r)
        if (size) {
            peer_tag=be_get(p,17,4); peer_tsn=be_get(p,29,4)
            if (phase=="cookie") { dtls_emit(r,size); exit }
        }
        if (peer_tag && be_get(p,5,4)==16909060) {
            pos=13
            while (pos<=n) {
                len=be_get(p,pos+2,2)
                if (phase=="data" && p[pos]==11 && len==4) {
                    data[1]=0; data[2]=255; data[3]=10; data[4]=13
                    size=sctp_data(r,5000,5000,peer_tag,1,0,0,53,data,4)
                    dtls_emit(r,size); exit
                }
                if (phase=="ack" && p[pos]==0 && p[pos+1]%4==3 && len==20) {
                    if (be_get(p,pos+4,4)!=peer_tsn || be_get(p,pos+8,4)!=0 || be_get(p,pos+12,4)!=53) exit 1
                    if (p[pos+16]!=255 || p[pos+17]!=0 || p[pos+18]!=13 || p[pos+19]!=10) exit 1
                    size=sctp_sack(r,5000,5000,peer_tag,peer_tsn,65536)
                    dtls_emit(r,size); exit
                }
                pos+=int((len+3)/4)*4
            }
        }
        at+=4+n
    }
}
