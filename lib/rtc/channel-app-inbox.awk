function app_notice(type,sid,ppid,b,n,    serial,slot,i,path){
	if(inbox["count"]>=64||inbox["bytes"]+n>131072)return 0
	serial=inbox["next"]+1;slot=(serial-1)%64
	if(serial>9007199254740991||(slot in inbox))return 0
	path=app_directory "/" slot ".data";printf "%s","">path
	for(i=1;i<=n;i++)printf "%c",b[i]>path
	close(path)
	inbox[slot]=serial;inbox[slot,"size"]=n;inbox["count"]++;inbox["bytes"]+=n;inbox["next"]=serial
	path=app_directory "/" slot ".meta"
	print serial,type,sid,ppid,n,channels[sid,"label"],channels[sid,"protocol"]>path
	if(type=="OPEN")print "mode",channels[sid,"unordered"]+0,channels[sid,"policy"]+0>path
	close(path)
	path=app_directory "/" slot ".ready";print serial>path;close(path)
	return 1
}
function app_report(){
	print channels["count"]+0,aq["count"]+0,aq["bytes"]+0,inbox["count"]+0,inbox["bytes"]+0,rx["used"]+0,sprintf("%.0f",tx["window"]),tx["active"]+0,tx["count"]+0,tx["flight"]+0,tx["cwnd"]+0,tx["peak"]+0,tx["fast-events"]+0,tx["timeouts"]+0,association["pr"]+0,aq["dropped"]+0,tx["forward-emissions"]+0,rx["forward-count"]+0,aq["abandoned-acked"]+0,rx["forward-freed"]+0,association["reset"]+0,aq["closed"]+0,reset["pending"]+0,reset["receive-pending"]+0,reset["want-pending"]+0,association["idata"]+0>app_metrics
	close(app_metrics)
}
function app_drain(    sid,size){
	for(sid in receive_streams){
		while(inbox["count"]<64&&inbox["bytes"]<=65536&&!(((inbox["next"]+0)%64) in inbox)){
			size=(association["idata"]?sctp_irx_forward_take(rx,sid,0,message):pr_rx_take(rx,sid,message))
			if(!size)size=(association["idata"]?sctp_irx_forward_take(rx,sid,1,message):sctp_rx_take_unordered(rx,sid,message))
			if(size<0)exit 1
			if(!size)break
			if(!app_message(message,size,sid))exit 1
		}
	}
}
function app_incoming(sid){
	if(!(sid in receive_streams)){
		if(receive_stream_count>=64)exit 1
		receive_streams[sid]=1;receive_stream_count++
	}
	app_drain()
}
function app_consume(serial,    slot,before,size){
	if(serial<1||serial>9007199254740991||serial!=int(serial))return 0
	slot=(serial-1)%64
	if(!(slot in inbox)||inbox[slot]!=serial)return 0
	inbox["count"]--;inbox["bytes"]-=inbox[slot,"size"]
	delete inbox[slot];delete inbox[slot,"size"]
	before=rx["used"]+0;app_drain()
	if(rx_ready&&association["state"]!="CLOSED"&&rx["used"]<before){
		size=sctp_rx_sack(rx,r,association["source"],association["dest"],peer_tag,channel_mtu())
		if(!size)exit 1
		channel_emit(r,size)
	}
	return 1
}
