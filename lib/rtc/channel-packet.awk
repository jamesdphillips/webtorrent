function channel_packet(p,n,    size,at,len,type,got_data,result){
	if(!peer_tag)exit 1
	for(at=13;at<=n;at+=int((len+3)/4)*4){
		len=be_get(p,at+2,2);type=p[at]
		if(association["state"]=="COOKIE-ECHOED"){if(type==4)channel_hb_receive(p,at);continue}
		if((association["idata"]?(type==0||type==192):type==64||type==194)||(type==194&&!association["pr"])){channel_abort("DATA mode");return}
		if(type==7||type==8||type==14){
			channel_shutdown_handle(p,n,at)
			if(association["state"]=="CLOSED")return
		}else if(type==11){if(len!=4)exit 1}
		else if(type==0||type==64){
			if(association["state"]=="SHUTDOWN-ACK-SENT"){channel_shutdown_repeat(8);return}
			if(stage!="open"||len<(type==64?21:17)||app_data(p,n,at)<0)exit 1
			got_data=1
		}else if(type==3){
			if(len<16||len!=16+4*be_get(p,at+12,2)+4*be_get(p,at+14,2))exit 1
			if(app_sack(p,n,at)<0)return
		}else if(type==192||type==194){
			if(stage!="open")return
			result=app_forward(p,n,at)
			if(result<0)return
			if(result>0)got_data=1
		}else if(type==130){
			if(stage!="open")return
			result=app_reset_packet(p,n,at);if(result<0)return
			if(result>0)got_data=1
		}else if(type==4||type==5){channel_hb_receive(p,at)
		}else if(type==6)exit 1
		else if(type>14&&type!=132){
			channel_unrecognized(p,n,at)
			if(type<128)break
		}
	}
	if(got_data){
		size=sctp_rx_sack(rx,r,association["source"],association["dest"],peer_tag,channel_mtu())
		if(!size)exit 1
		channel_emit(r,size)
		if(association["state"]=="SHUTDOWN-SENT")channel_shutdown_repeat(7)
	}
}
function channel_unrecognized(p,n,at){if(int(p[at]/64)%2)channel_error(p,n,at,6,channel_mtu());return 0}
function channel_error(p,n,at,cause,cap,    len,size,i,b){
 len=be_get(p,at+2,2);if(len<4||at+len-1>n)return 0
 if(cap&&len>cap-20)len=cap-20
 size=sctp_frame(b,association["source"],association["dest"],peer_tag,9,len+8);if(!size)return 0
 be_put(b,17,cause,2);be_put(b,19,len+4,2)
 for(i=0;i<len;i++)b[21+i]=p[at+i]
 sctp_checksum(b,size);channel_emit(b,size);return 1
}
function channel_abort(reason){
	if(!sctp_frame(r,association["source"],association["dest"],peer_tag,6,8))exit 1
	be_put(r,17,13,2);be_put(r,19,4,2)
	sctp_checksum(r,20);channel_emit(r,20);association["state"]="CLOSED";stage="closed"
	if(length(closed)){print (length(reason)?reason:"unsent ACK")>closed;close(closed)}
	return -1
}
