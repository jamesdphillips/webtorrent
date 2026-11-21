# SHUTDOWN carries only cumulative progress; preserve existing gap acknowledgements.
function app_shutdown_cumulative(cum,    delta,head,i,id,g,ng,owners,result){
	delta=sctp_send_delta(cum,tx["ack"])
	if(delta>=2147483648)return 0
	head=tx["head"]
	for(i=0;i<tx["count"];i++)owners[i]=tx[(head+i)%64,"message"]
	for(i=delta;i<tx["count"];i++){
		id=(head+i)%64
		if(!tx[id,"gap"])continue
		if(ng&&g[ng,"end"]==i-delta)g[ng,"end"]++
		else{ng++;g[ng,"start"]=g[ng,"end"]=i-delta+1}
	}
	result=sctp_send_ack(tx,cum,tx["advertised"],g,ng,now)
	if(result==-2)return channel_abort("unsent shutdown ACK")
	if(result<=0)return result
	for(i=0;i<tx["freed"];i++)app_queue_release((head+i)%64,owners[i])
	app_partial_sync();return 1
}
