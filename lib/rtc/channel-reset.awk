function app_reset_init(){
	if(!association["reset"])return 1
	return sr_init(reset,first_tsn,peer_tsn,association["outbound"],association["inbound"],now)
}
function app_reset_queued(sid,    i,id){
	for(i=0;i<aq["count"];i++){
		id=(aq["head"]+i)%128
		if(aq[id,"sid"]==sid)return 1
	}
	return 0
}
function app_reset_wanted(    sid,waiting){
	for(sid in channels)if(sid~/^[0-9]+$/&&sr_peer_blocked(reset,sid)){
		channels[sid,"closing"]=1
		if(app_reset_queued(sid))waiting=1
	}
	return !waiting
}
function app_reset_complete(    sid){
	if(!reset["complete"])return
	if(reset["result"]>1){channel_abort("stream reset denied");exit 1}
	if(reset["apply-outgoing"])for(sid in channels)if(sid~/^[0-9]+$/&&sr_blocked(reset,sid)){
		channels[sid,"next"]=0;channels[sid,"closing"]=channels[sid,"out-reset"]=1
		delete channels[sid,"mid",0];delete channels[sid,"mid",1]
	}
	tx["errors"]=0;sr_finish(reset)
}
function app_reset_pump(    sid,ids,n){
	if(!reset["ready"]||association["state"]!="ESTABLISHED")return 0
	app_reset_complete();app_reset_receive();app_reset_closed()
	if(reset["want-pending"]){
		if(app_reset_wanted())sr_accept_incoming(reset,(tx["next"]+4294967295)%4294967296,now,tx["rto"])
	}else if(!reset["pending"]&&!reset["complete"]){
		for(sid in channels)if(sid~/^[0-9]+$/&&channels[sid,"closing"]&&!channels[sid,"out-reset"]&&!app_reset_queued(sid)){
			ids[1]=sid
			if(!sr_begin(reset,13,ids,1,(tx["next"]+4294967295)%4294967296,now,tx["rto"],"")){channel_abort("invalid reset request");exit 1}
			break
		}
	}
	n=sr_reply(reset,packet_out,association["source"],association["dest"],peer_tag,now)
	if(n)channel_emit(packet_out,n)
	n=sr_emit(reset,packet_out,association["source"],association["dest"],peer_tag,now)
	if(n)channel_emit(packet_out,n)
	return 1
}
function app_reset_tick(    result){
	if(!reset["ready"])return
	result=sr_tick(reset,now,tx["errors"]+0)
	if(result<0){channel_abort("stream reset timeout");exit 1}
	tx["errors"]+=reset["error-increment"]
}
