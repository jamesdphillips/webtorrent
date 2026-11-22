function sctp_iforward(r,source,dest,tag,cum,streams,count,    size,i,at){
    if(!sctp_idata_uint(cum,4294967295)||!sctp_idata_uint(count,509))return 0
    for(i=1;i<=count;i++)if(!((i,"sid") in streams)||!((i,"unordered") in streams)||!((i,"mid") in streams)||!sctp_idata_uint(streams[i,"sid"],65535)||!sctp_idata_uint(streams[i,"unordered"],1)||!sctp_idata_uint(streams[i,"mid"],4294967295))return 0
    if(!sctp_init(r,source,dest,tag,cum))return 0
    size=20+8*count;for(i=13;i<=size;i++)r[i]=0
    be_put(r,5,tag,4);r[13]=194;be_put(r,15,size-12,2);be_put(r,17,cum,4)
    for(i=1;i<=count;i++){
        at=21+8*(i-1);be_put(r,at,streams[i,"sid"],2)
        be_put(r,at+2,streams[i,"unordered"],2);be_put(r,at+4,streams[i,"mid"],4)
    }
    sctp_checksum(r,size);return size
}
# Reserved flags/entry bits are ignored, as RFC 8260 requires.
function sctp_iforward_fields(p,n,at,f,    key,len,i,pos){
    for(key in f)delete f[key]
    if(at<13||at!=int(at)||at+7>n||p[at]!=194)return 0
    len=be_get(p,at+2,2);if(len<8||(len-8)%8||at+len-1>n)return 0
    f["cum"]=be_get(p,at+4,4);f["count"]=(len-8)/8
    for(i=1;i<=f["count"];i++){
        pos=at+8+8*(i-1);f[i,"sid"]=be_get(p,pos,2)
        f[i,"unordered"]=be_get(p,pos+2,2)%2;f[i,"mid"]=be_get(p,pos+4,4)
    }
    return 1
}
