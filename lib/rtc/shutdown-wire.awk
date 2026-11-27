function shutdown_packet(s,type,cum,reflect,out,    n,i,tag){
	if(type!=7&&type!=8&&type!=14)return 0
	tag=(reflect>=0?reflect:s["peer-tag"])
	if((reflect>=0&&type!=14)||(type==7&&!uint(cum,4294967295)))return 0
	n=sctp_frame(out,s["source"],s["dest"],tag,type,(type==7?8:4));if(!n)return 0
	out[14]=(reflect>=0)
	if(type==7)be_put(out,17,cum,4)
	sctp_checksum(out,n);return n
}
function shutdown_chunk(s,p,n,at,    type,len,tag){
	if(at<13||at!=int(at)||at+3>n)return 0
	type=p[at];len=be_get(p,at+2,2)
	if((type!=7&&type!=8&&type!=14)||len!=(type==7?8:4)||at+len-1>n)return 0
	if(type==14&&(at!=13||n!=16))return 0
	tag=(type==14&&p[at+1]%2?s["peer-tag"]:s["tag"])
	if(type==8&&s["state"]=="CLOSED")tag=-1
	if(!sctp_valid(p,n,tag)||be_get(p,1,2)!=s["dest"]||be_get(p,3,2)!=s["source"])return 0
	return type
}
