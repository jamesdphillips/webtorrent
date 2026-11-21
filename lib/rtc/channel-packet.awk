function channel_packet(p,n,    size,at,len,type,i,sid,got_data,result,expected){
	if(!peer_tag)exit 1
	for(at=13;at<=n;at+=int((len+3)/4)*4){
		len=be_get(p,at+2,2);type=p[at]
		if((association["idata"]?(type==0||type==192):type==64||type==194)||(type==194&&!association["pr"])){channel_abort("DATA mode");return}
		if(type==7||type==8||type==14){
			channel_shutdown_handle(p,n,at)
			if(association["state"]=="CLOSED")return
		}else if(type==11){if(len!=4)exit 1}
		else if(type==0){
			if(association["state"]=="SHUTDOWN-ACK-SENT"){channel_shutdown_repeat(8);return}
			if(stage!="open"||len<17||app_data(p,n,at)<0)exit 1
			got_data=1
		}else if(type==3){
			if(len<16||len!=16+4*be_get(p,at+12,2)+4*be_get(p,at+14,2))exit 1
			if(app_sack(p,n,at)<0)return
		}else if(type==192){
			if(stage!="open")return
			result=app_forward(p,n,at)
			if(result<0)return
			if(result>0)got_data=1
		}else if(type==130){
			if(stage!="open")return
			result=app_reset_packet(p,n,at);if(result<0)return
			if(result>0)got_data=1
		}else if(type==4){
			# Echo HEARTBEAT information unchanged, with the peer verification tag.
			for(i in r)delete r[i]
			size=12+int((len+3)/4)*4
			for(i=1;i<=12;i++)r[i]=p[i]
			be_put(r,1,association["source"],2);be_put(r,3,association["dest"],2)
			be_put(r,5,peer_tag,4)
			for(i=13;i<=size;i++)r[i]=p[at+i-13]
			r[13]=5;r[14]=0;sctp_checksum(r,size);channel_emit(r,size)
		}else if(type==6)exit 1
	}
	if(got_data){
		size=sctp_rx_sack(rx,r,association["source"],association["dest"],peer_tag,1200)
		if(!size)exit 1
		channel_emit(r,size)
		if(association["state"]=="SHUTDOWN-SENT")channel_shutdown_repeat(7)
	}
}
function channel_unrecognized(p,n,at,    len,size,i){
	len=be_get(p,at+2,2);size=20+int((len+3)/4)*4
	if(at+len-1>n||size>4096)return 0
	for(i in r)delete r[i]
	for(i=1;i<=size;i++)r[i]=0
	be_put(r,1,association["source"],2);be_put(r,3,association["dest"],2);be_put(r,5,peer_tag,4)
	r[13]=9;be_put(r,15,len+8,2);be_put(r,17,6,2);be_put(r,19,len+4,2)
	for(i=0;i<len;i++)r[21+i]=p[at+i]
	sctp_checksum(r,size);channel_emit(r,size);return 0
}
function channel_abort(reason,    i){
	for(i in r)delete r[i]
	for(i=1;i<=20;i++)r[i]=0
	be_put(r,1,association["source"],2);be_put(r,3,association["dest"],2);be_put(r,5,peer_tag,4)
	r[13]=6;be_put(r,15,8,2);be_put(r,17,13,2);be_put(r,19,4,2)
	sctp_checksum(r,20);channel_emit(r,20);association["state"]="CLOSED";stage="closed"
	if(length(closed)){print (length(reason)?reason:"unsent ACK")>closed;close(closed)}
	return -1
}
