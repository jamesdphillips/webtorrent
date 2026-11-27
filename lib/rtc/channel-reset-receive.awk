function app_reset_mark(    sid){
	for(sid in receive_streams)if(sr_contains(reset,"receive",sid)){
		if(!sctp_rx_defer(rx,sid,reset["receive-last"]))return 0
	}
	for(sid in channels)if(sid~/^[0-9]+$/&&sr_contains(reset,"receive",sid)){
		if(!sctp_rx_defer(rx,sid,reset["receive-last"]))return 0
		channels[sid,"closing"]=1
	}
	return 1
}
function app_reset_conflict(d,    i,j,key,sid,affected){
	for(i=1;i<=d["count"];i++)if(d[i,"type"]==13){
		for(key in rx)if(index(key,"defer" SUBSEP)==1){
			sid=substr(key,length("defer" SUBSEP)+1)+0;affected=!d[i,"count"]
			for(j=1;j<=d[i,"count"];j++)if(d[i,j]==sid)affected=1
			if(affected&&rx[key]!=d[i,"last"])return 1
		}
	}
	return 0
}
function app_reset_packet(p,n,at,    d,result,i,requests){
	if(!reset["ready"])return channel_unrecognized(p,n,at)
	if(sr_parse(p,n,at,d)<0)return channel_abort("invalid RE-CONFIG")
	reset["deny-receive"]=app_reset_conflict(d)
	result=sr_input(reset,d,rx["cum"],tx["next"],now);reset["deny-receive"]=0
	if(result<0)return channel_abort("invalid reset state")
	if(result==1&&reset["receive-pending"]&&!app_reset_mark())return channel_abort("overlapping stream reset")
	if(d["report"])app_reset_parameter_error(p,n,d["unknown-at"])
	for(i=1;i<=d["count"];i++)if(d[i,"type"]!=16)requests=1
	app_reset_wanted();return requests
}
function app_reset_receive(    key,t,sid,n){
	if(!sr_receive_ready(reset,rx["cum"]))return 0
	app_drain()
	for(key in rx)if(index(key,"len" SUBSEP)==1){
		t=substr(key,length("len" SUBSEP)+1)+0
		if(!(("held",t) in rx)&&sr_contains(reset,"receive",rx["sid",t]))return 0
	}
	for(sid in receive_streams)if(sr_contains(reset,"receive",sid)){
		if(!app_receive_reset(sid))return 0
	}
	for(sid in channels)if(sid~/^[0-9]+$/&&sr_contains(reset,"receive",sid)){
		if(!app_receive_reset(sid))return 0
		channels[sid,"closing"]=channels[sid,"in-reset"]=1
	}
	if(!sr_receive_done(reset,rx["cum"]))return 0
	for(sid in receive_streams)if(!(sid in channels)&&sr_contains(reset,"receive",sid)){
		n=app_receive_release(sid)
		if(n<0){channel_abort("invalid held DATA");exit 1}
		if(n)app_incoming(sid)
	}
	return 1
}
function app_data(p,n,at,    sid,tsn,result){
	sid=be_get(p,at+8,2);tsn=be_get(p,at+4,4)
	if(reset["ready"]&&sr_hold(reset,sid,tsn)&&!sctp_rx_defer(rx,sid,reset["receive-last"]))return -1
	result=(association["idata"]?sctp_irx_put(rx,p,at,n):sctp_rx_put(rx,p,at,n))
	if(result>=0)app_incoming(sid)
	return result
}
function app_receive_reset(sid){
	if(association["idata"])return sctp_rx_defer(rx,sid,reset["receive-last"])&&sctp_irx_reset(rx,sid)==1
	rx["next",sid]=0;delete rx["skip",sid];return 1
}
function app_receive_release(sid){return association["idata"]?sctp_irx_release(rx,sid):sctp_rx_release(rx,sid)}
function app_reset_parameter_error(p,n,at,    len,size,i,b){
	len=be_get(p,at+2,2);size=20+4*int((len+3)/4)
	if(at+len-1>n||size>4096)return 0
	if(!sctp_frame(b,association["source"],association["dest"],peer_tag,9,len+8))return 0
	be_put(b,17,8,2);be_put(b,19,len+4,2)
	for(i=0;i<len;i++)b[21+i]=p[at+i]
	sctp_checksum(b,size);channel_emit(b,size);return 1
}
