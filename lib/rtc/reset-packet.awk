# Caller authenticates the association and verifies CRC before parsing a chunk.
# -1 rejects malformed input atomically; otherwise returns recognized count.
function sr_parse(p,n,at,out,    d,key,end,pos,len,type,k,scanned,unknown){
	if(!sr_uint(n,4096)||n%4||at<13||at!=int(at)||at+3>n||p[at]!=130)return -1
	len=be_get(p,at+2,2);end=at+len
	if(len<8||end>n+1)return -1
	for(pos=at+4;pos<end;pos+=4*int((len+3)/4)){
		if(++scanned>2||pos+3>=end)return -1
		len=be_get(p,pos+2,2);type=be_get(p,pos,2)
		if(len<4||pos+len>end)return -1
		if(type<13||type>18){
			unknown=1;d["unknown"]=type;d["unknown-at"]=pos;d["report"]=int(type/16384)%2
			if(type<32768){d["stopped"]=1;break}
			continue
		}
		if(sr_parameter(p,pos,len,d,++k)<0)return -1
	}
	if(!unknown&&k==2&&!sr_pair(d[1,"type"],d[2,"type"]))return -1
	d["count"]=k+0
	for(key in out)delete out[key]
	for(key in d)out[key]=d[key]
	return k+0
}
function sr_encode(out,source,dest,tag,d,    p,key,n,at,i,len,size){
	if((d["count"]!=1&&d["count"]!=2)||(d["count"]==2&&!sr_pair(d[1,"type"],d[2,"type"])))return 0
	n=16
	for(i=1;i<=d["count"];i++){
		len=sr_length(d,i);if(!len)return 0
		size[i]=len;n+=4*int((len+3)/4)
	}
	if(n>4096||!sctp_init(p,source,dest,tag,0))return 0
	for(i=13;i<=n;i++)p[i]=0
	be_put(p,5,tag,4);p[13]=130
	len=size[d["count"]];be_put(p,15,n-12-4*int((len+3)/4)+len,2);at=17
	for(i=1;i<=d["count"];i++){sr_put_parameter(p,at,d,i,size[i]);at+=4*int((size[i]+3)/4)}
	sctp_checksum(p,n)
	for(key in out)delete out[key]
	for(i=1;i<=n;i++)out[i]=p[i]
	return n
}
