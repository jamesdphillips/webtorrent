function sctp_idata_uint(n,max){return n>=0&&n<=max&&n==int(n)}
# Encode one I-DATA packet; capability and stream state belong to the caller.
function sctp_idata(r,source,dest,tag,tsn,sid,mid,flags,value,data,n,    size,i){
	if(!sctp_idata_uint(sid,65535)||!sctp_idata_uint(mid,4294967295)||!sctp_idata_uint(flags,15)||!sctp_idata_uint(value,4294967295)||n<1||n>4064||n!=int(n))return 0
	for(i=1;i<=n;i++)if(!(i in data)||!sctp_idata_uint(data[i],255))return 0
	if(!sctp_init(r,source,dest,tag,tsn))return 0
	size=12+int((20+n+3)/4)*4
	for(i=13;i<=size;i++)r[i]=0
	be_put(r,5,tag,4);r[13]=64;r[14]=flags;be_put(r,15,20+n,2)
	be_put(r,17,tsn,4);be_put(r,21,sid,2);be_put(r,25,mid,4);be_put(r,29,value,4)
	for(i=1;i<=n;i++)r[32+i]=data[i]
	sctp_checksum(r,size);return size
}
# Read a chunk only after the caller validates the packet CRC and verification tag.
function sctp_idata_fields(p,n,at,f,    key,len,flags,begin){
	for(key in f)delete f[key]
	if(at<13||at!=int(at)||at+19>n||p[at]!=64)return 0
	len=be_get(p,at+2,2);if(len<21||at+len-1>n)return 0
	flags=p[at+1]%16;begin=int(flags/2)%2
	f["tsn"]=be_get(p,at+4,4);f["sid"]=be_get(p,at+8,2);f["mid"]=be_get(p,at+12,4)
	f["unordered"]=int(flags/4)%2;f["begin"]=begin;f["end"]=flags%2;f["immediate"]=int(flags/8)
	if(begin){f["ppid"]=be_get(p,at+16,4);f["fsn"]=0}else f["fsn"]=be_get(p,at+16,4)
	f["offset"]=at+20;f["length"]=len-20;return len-20
}
