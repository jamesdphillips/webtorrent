function channel_peer_init(){
	if(rx_ready&&peer_tag==association["peer-tag"]&&peer_tsn==association["peer-tsn"])return 1
	if(opened||sent||tx["active"])return 0
	peer_tag=association["peer-tag"];peer_tsn=association["peer-tsn"]
	rx_ready=(association["idata"]?sctp_irx_init(rx,peer_tsn,association["inbound"],4194304,1024,256):sctp_rx_init(rx,peer_tsn,association["inbound"],65536))&&app_peer_init()
	return rx_ready
}
function channel_receive(p,n,    action,i,c,at){
	if(pending!="")exit 1
	if(!sctp_valid(p,n,-1)||be_get(p,1,2)!=association["dest"]||be_get(p,3,2)!=association["source"])return 0
	for(at=13;at<=n;at+=int((be_get(p,at+2,2)+3)/4)*4)if(p[at]==14&&(at!=13||n!=16))return 0
	if(association["state"]=="CLOSED"){
		if(n==16&&p[13]==8)channel_shutdown_handle(p,n,13)
		return 1
	}
	if(association["state"]=="SHUTDOWN-ACK-SENT"&&p[13]==1){channel_shutdown_repeat(8);return 1}
	if(length(cookie_request)&&p[13]==1){
		action=assoc_offer(association,p,n,local_tag,first_tsn,now,c)
		if(action)channel_cookie_request("seal",c,action)
		return 1
	}
	if(length(cookie_request)&&p[13]==10){
		action=assoc_cookie_extract(p,n,c)
		if(action){
			for(i in cookie_packet)delete cookie_packet[i]
			for(i=1;i<=n;i++)cookie_packet[i]=p[i]
			cookie_packet_size=n;channel_cookie_request("auth",c,action)
		}
		return 1
	}
	if(n==16&&p[13]==14&&p[14]%2&&be_get(p,5,4)==peer_tag)return channel_shutdown_handle(p,n,13)
	if(be_get(p,5,4)!=local_tag)return 0
	shutdown_alive(association,now)
	action=assoc_receive(association,handshake,p,n,now,r)
	if(action==-1)exit 1
	if(action>0){
		if(!channel_peer_init())exit 1
		stage="cookie";channel_emit(r,action)
	}else if(action==-2)stage="open"
	if((association["state"]=="ESTABLISHED"||association["state"]~/^SHUTDOWN-/)&&p[13]!=2)channel_packet(p,n)
	return 1
}
