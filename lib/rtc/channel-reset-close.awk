function app_close(sid){
	if(!reset["ready"]||!app_sid(sid))return 0
	sid+=0
	if(!(sid in channels))return 0
	channels[sid,"closing"]=1;return 1
}
function app_reset_closed(    sid,i,n,close_ids,count){
	for(sid in channels)if(sid~/^[0-9]+$/&&channels[sid,"in-reset"]&&channels[sid,"out-reset"]&&!app_reset_queued(sid))close_ids[++count]=sid
	for(i=1;i<=count;i++){
		sid=close_ids[i]
		if(!app_channel_closed(sid))return 0
		n=app_receive_release(sid)
		if(n<0){channel_abort("invalid held DATA");exit 1}
		if(n>0)app_incoming(sid)
	}
	return 1
}

function app_channel_closed(sid,    b,key,prefix){
 if(!app_notice("CLOSE",sid,0,b,0))return 0
 prefix=sid SUBSEP
 for(key in channels)if(key==sid||index(key,prefix)==1)delete channels[key]
 channels["count"]--;aq["closed"]++
 if(sid in receive_streams){delete receive_streams[sid];receive_stream_count--}
 return 1
}
