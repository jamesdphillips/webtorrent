function channel_cookie_request(mode,b,size,    i){
	if(pending!=""||!length(cookie_request))return 0
	for(i in cookie_payload)delete cookie_payload[i]
	printf "%s","">cookie_input
	for(i=1;i<=size;i++){cookie_payload[i]=b[i];printf "%c",b[i]>cookie_input}
	close(cookie_input)
	pending=mode;print mode>cookie_request;close(cookie_request)
	return 1
}
function channel_cookie_result(mode,hex,    i,size,action,was_open,c){
	if(mode=="rejected"){
		if(pending!="auth"||length(hex))exit 1
		pending=""
		for(i in cookie_packet)delete cookie_packet[i]
		for(i in cookie_payload)delete cookie_payload[i]
		return
	}
	size=(mode=="signed"?84:52)
	if((mode!="signed"&&mode!="verified")||pending!=(mode=="signed"?"seal":"auth")||length(hex)!=size*2||hex!~/^[0-9a-f]+$/)exit 1
	for(i=1;i<=size;i++)c[i]=ice_hex_byte(hex,i*2-1)
	for(i=1;i<=52;i++)if(c[i]!=cookie_payload[i])exit 1
	pending=""
	if(mode=="signed"){
		action=assoc_offer_packet(association,c,size,r)
		if(!action)exit 1
		channel_emit(r,action)
	}else{
		action=assoc_cookie_commit(association,c,cookie_packet,cookie_packet_size,now,r)
		if(action==-3)channel_emit(r,24)
		else if(action>0){
			if(!channel_peer_init())exit 1
			stage="open";channel_emit(r,action)
			channel_packet(cookie_packet,cookie_packet_size)
		}
	}
	for(i in cookie_packet)delete cookie_packet[i]
	for(i in cookie_payload)delete cookie_payload[i]
}
