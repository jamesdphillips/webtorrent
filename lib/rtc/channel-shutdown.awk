function channel_shutdown_pending(){return aq["count"]||tx["active"]||("forward" in tx)||reset["pending"]||reset["receive-pending"]||reset["want-pending"]}
function channel_shutdown_report(){
	if(association["state"]!="CLOSED"||!association["sh-complete"])return
	stage="closed"
	if(length(shutdown_closed)){printf "complete %.0f %d %d\n",now,association["sh-rto"],association["sh-final-sent"]+0>shutdown_closed;close(shutdown_closed)}
}
function channel_shutdown_handle(p,n,at,    type,result,size){
	type=shutdown_chunk(association,p,n,at);if(!type)return 0
	if(type==7&&(association["state"]=="ESTABLISHED"||association["state"]~/^SHUTDOWN-/)){
		result=app_shutdown_cumulative(be_get(p,at+4,4));if(result<0)return 1
	}
	size=shutdown_receive(association,p,n,at,now,channel_shutdown_pending(),rx["cum"],tx["rto"],shutdown_out)
	if(size>0)channel_emit(shutdown_out,size)
	if(size==-2||association["state"]=="CLOSED")channel_shutdown_report()
	return 1
}
function channel_shutdown_progress(tick,    size){
	size=shutdown_step(association,now,channel_shutdown_pending(),rx["cum"],shutdown_out)
	if(size>0)channel_emit(shutdown_out,size)
	if(!tick)return
	size=shutdown_tick(association,now,rx["cum"],shutdown_out)
	if(size<0){channel_abort("shutdown timeout");return}
	if(size>0)channel_emit(shutdown_out,size)
}
function channel_shutdown_repeat(type,    size){
	size=shutdown_packet(association,type,rx["cum"],-1,shutdown_out)
	if(!size)exit 1
	channel_emit(shutdown_out,size);shutdown_arm(association,now)
}
