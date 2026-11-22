# Capability and stream state belong to the caller.
function sctp_idata(r,source,dest,tag,tsn,sid,mid,flags,value,data,n){return sctp_user_packet(r,source,dest,tag,tsn,sid,mid,value,data,n,flags,1)}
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
