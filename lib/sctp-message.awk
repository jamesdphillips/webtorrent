# Whole, unfragmented DATA and cumulative SACK encoding; no reliability loop.
function sctp_data(r,source,dest,tag,tsn,stream,seq,ppid,data,n,    size,i) {
    if (n<1 || n>4068 || n!=int(n) || stream<0 || stream>65535 || stream!=int(stream)) return 0
    if (seq<0 || seq>65535 || seq!=int(seq) || ppid<0 || ppid>4294967295 || ppid!=int(ppid)) return 0
    for (i=1; i<=n; i++)
        if (!(i in data) || data[i]<0 || data[i]>255 || data[i]!=int(data[i])) return 0
    # INIT's field checks also bound the common ports, tag, and initial TSN.
    if (!sctp_init(r,source,dest,tag,tsn)) return 0
    size=12+int((16+n+3)/4)*4
    for (i=13; i<=size; i++) r[i]=0
    be_put(r,5,tag,4); r[14]=3; be_put(r,15,16+n,2)
    be_put(r,17,tsn,4); be_put(r,21,stream,2); be_put(r,23,seq,2); be_put(r,25,ppid,4)
    for (i=1; i<=n; i++) r[28+i]=data[i]
    sctp_checksum(r,size)
    return size
}
function sctp_sack(r,source,dest,tag,tsn,window,    i) {
    if (window<0 || window>4294967295 || window!=int(window)) return 0
    if (!sctp_init(r,source,dest,tag,tsn)) return 0
    for (i=13; i<=28; i++) r[i]=0
    be_put(r,5,tag,4); r[13]=3; be_put(r,15,16,2)
    be_put(r,17,tsn,4); be_put(r,21,window,4)
    sctp_checksum(r,28)
    return 28
}
