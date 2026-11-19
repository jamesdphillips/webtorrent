function utp_uint(n,max){return n>=0 && n<=max && n==int(n)}
function utp_delta(a,b){return (a-b+65536)%65536}
function utp_decode(b,n,h,    key,at,ext,following,len){
	for(key in h)delete h[key]
	if(n<20 || n>65535 || b[1]%16!=1 || int(b[1]/16)>4)return 0
	h["type"]=int(b[1]/16);h["id"]=be_get(b,3,2)
	h["time"]=be_get(b,5,4);h["delay"]=be_get(b,9,4)
	h["window"]=be_get(b,13,4);h["seq"]=be_get(b,17,2);h["ack"]=be_get(b,19,2)
	at=21;ext=b[2];h["sack_len"]=0
	while(ext){
		if(at+1>n)return 0
		following=b[at];len=b[at+1]
		if(at+1+len>n)return 0
		if(ext==1){
			if(h["sack_len"] || len<4 || len%4)return 0
			h["sack_at"]=at+2;h["sack_len"]=len
		}
		if(ext==2 && len!=8)return 0
		at+=len+2;ext=following
	}
	h["body"]=at;h["size"]=n-at+1
	return !(h["type"]==0 && !h["size"]) && !(h["type"]>=2 && h["size"])
}
function utp_sacked(h,b,seq,    offset){
	offset=utp_delta(seq,h["ack"])-2
	return offset>=0 && offset<h["sack_len"]*8 && int(b[h["sack_at"]+int(offset/8)]/2^(offset%8))%2
}
function utp_encode(h,data,size,b,    keys,count,i,key,len,at){
	count=split("type id time delay window seq ack",keys," ")
	for(i=1;i<=count;i++){
		key=keys[i]
		if(!(key in h) || !utp_uint(h[key],key=="type"?4:(key=="id" || key=="seq" || key=="ack"?65535:4294967295)))return 0
	}
	len=h["sack_len"]+0
	if(!utp_uint(len,252) || (len && (len<4 || len%4)) || !utp_uint(size,65515))return 0
	at=21+(len?len+2:0)
	if(at+size-1>65535 || (h["type"]==0 && !size) || (h["type"]>=2 && size))return 0
	for(i=1;i<=size;i++)if(!utp_uint(data[i],255))return 0
	for(i=1;i<=len;i++)if(!utp_uint(h["sack",i],255))return 0
	b[1]=h["type"]*16+1;b[2]=(len?1:0)
	be_put(b,3,h["id"],2);be_put(b,5,h["time"],4);be_put(b,9,h["delay"],4)
	be_put(b,13,h["window"],4);be_put(b,17,h["seq"],2);be_put(b,19,h["ack"],2)
	if(len){b[21]=0;b[22]=len;for(i=1;i<=len;i++)b[22+i]=h["sack",i]}
	for(i=1;i<=size;i++)b[at+i-1]=data[i]
	return at+size-1
}
