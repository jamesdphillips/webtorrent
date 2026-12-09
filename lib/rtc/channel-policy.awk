function app_mode(mode,value,f,    type){
	if(mode==""||mode=="ordered")type=0
	else if(mode=="unordered")type=128
	else if(mode=="rexmit")type=1
	else if(mode=="rexmit-unordered")type=129
	else if(mode=="timed")type=2
	else if(mode=="timed-unordered")type=130
	else return 0
	if(type%128){if(!association["pr"]||value==""||!uint(value,4294967295))return 0}
	else if(value!=""&&value!=0)return 0
	f["type"]=type;f["policy"]=type%128;f["value"]=value+0
	return 1
}
function app_partial_sync(    i,id,j){
	for(i=0;i<aq["count"];i++){
		id=(aq["head"]+i)%128
		if(tx["m",id,"cancelled"]&&!aq[id,"cancelled"]){
			aq[id,"cancelled"]=1;aq["dropped"]++
			aq["abandoned-acked"]+=aq[id,"acked"]
			if(aq[id,"sent"]<aq[id,"size"])aq["unsent"]--
			for(j=1;j<=aq[id,"size"];j++)delete aq[id,j]
			aq["bytes"]-=aq[id,"size"];aq[id,"payload-freed"]=1
		}
	}
	for(i=0;aq["unsent"]&&i<128;i++){
		id=aq["send-head"]
		if(((id,"size") in aq)&&!aq[id,"cancelled"]&&aq[id,"sent"]<aq[id,"size"])break
		aq["send-head"]=(id+1)%128
	}
	app_queue_collect()
	if(association["idata"]||!aq["unsent"])app_schedule()
}
function app_forward(p,n,at,    result,before){
	if(!rx["pr"])return channel_unrecognized(p,n,at)
	before=rx["used"]+0;result=(association["idata"]?sctp_irx_forward(rx,p,n,at):pr_rx_packet(rx,p,n,at))
	if(result<0)return channel_abort("invalid FORWARD TSN")
	rx["forward-count"]++
	rx["forward-freed"]+=before-rx["used"]
	app_drain();return result
}
