function app_queue_put(b,n,sid,seq,ppid,control,    id,i,limit,policy,value){
	limit=(control?131072:130048)
	if(n<1||n>peer_max||n!=int(n)||aq["count"]>=128||aq["bytes"]+n>limit||(!control&&aq["applications"]>=64))return 0
	id=(aq["tail"]+1)%128;policy=(control?0:channels[sid,"policy"]);value=(control?0:channels[sid,"value"])
	if(!pr_send_queue(tx,id,policy,value,now))return 0
	if(!aq["unsent"])aq["send-head"]=id
	aq["tail"]=id;aq["count"]++;aq["bytes"]+=n;aq["unsent"]++
	if(!control)aq["applications"]++
	aq[id,"size"]=n;aq[id,"sid"]=sid;aq[id,"seq"]=seq;aq[id,"ppid"]=ppid;aq[id,"control"]=control
	for(i=1;i<=n;i++)aq[id,i]=b[i]
	return 1
}
function app_queue_release(slot,id){
	if((slot,"message") in pieces)aq[id,"acked"]+=pieces[slot,"size"]
	delete pieces[slot,"message"];delete pieces[slot,"offset"];delete pieces[slot,"size"];delete pieces[slot,"fsn"]
}
function app_queue_collect(    id,size,i,keys,n){
	while(aq["count"]){
		id=aq["head"];if(!pr_send_close(tx,id))break
		size=aq[id,"size"]
		if(!aq[id,"payload-freed"]){for(i=1;i<=size;i++)delete aq[id,i];aq["bytes"]-=size}
		aq["count"]--;if(!aq[id,"control"])aq["applications"]--
		n=split("size sid seq ppid control sent acked unordered cancelled payload-freed fsn",keys," ")
		for(i=1;i<=n;i++)delete aq[id,keys[i]]
		aq["head"]=(aq["head"]+1)%128
	}
}
