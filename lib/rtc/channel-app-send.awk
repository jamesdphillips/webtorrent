function app_emit_slot(slot,    id,offset,size,i,b,n,bits){
	id=pieces[slot,"message"];offset=pieces[slot,"offset"];size=pieces[slot,"size"]
	for(i=1;i<=size;i++)b[i]=aq[id,offset+i]
	bits=(offset==0?2:0)+(offset+size==aq[id,"size"]?1:0)+4*aq[id,"unordered"]
	n=sctp_user_packet(packet_out,association["source"],association["dest"],peer_tag,tx[slot,"tsn"],aq[id,"sid"],aq[id,"seq"],(association["idata"]&&offset?pieces[slot,"fsn"]:aq[id,"ppid"]),b,size,bits,association["idata"]+0)
	if(!n)exit 1
	channel_emit(packet_out,n)
}
function app_pump(    batch,id,size,left,slot,probe,tries,result,u,seq,n){
	if(association["state"]!~/^(ESTABLISHED|SHUTDOWN-PENDING|SHUTDOWN-RECEIVED)$/)return 0
	app_partial_sync()
	app_reset_pump()
	for(tries=0;tries<132&&batch<4;tries++){
		if(tx["forward-pending"]){
			n=pr_send_emit(tx,packet_out,association["source"],association["dest"],peer_tag,now,channel_mtu())
			if(!n)exit 1
			channel_emit(packet_out,n);batch++;continue
		}
		slot=sctp_send_retry_slot(tx)
		if(slot>=0){
			result=pr_send_retry(tx,slot,now)
			if(result==2){app_partial_sync();continue}
			if(!result)break
		}else{
			if(!aq["unsent"])break
			id=aq["send-head"];if(association["idata"]||!aq[id,"sent"]||aq[id,"sent"]==aq[id,"size"])id=app_schedule();if(id<0)break
			left=aq[id,"size"]-aq[id,"sent"];size=(association["idata"]?schedule[aq[id,"sid"],"size"]:(left>tx["payload"]?tx["payload"]:left));probe=0
			if(size>tx["window"]){
				if(!tx["advertised"]&&!tx["count"])probe=1
				else if(tx["window"]&&!tx["count"]){
					if(!("credit-due" in aq))aq["credit-due"]=now+tx["rto"]
					if(now<aq["credit-due"])break
					size=tx["window"];aq["credit-due"]=now+tx["rto"]
				}else break
			}else delete aq["credit-due"]
			u=aq[id,"unordered"]+0;seq=aq[id,"seq"]+0
			if(!aq[id,"sent"]&&!aq[id,"control"]){u=channels[aq[id,"sid"],"unordered"]&&channels[aq[id,"sid"]]=="open";seq=(u?0:channels[aq[id,"sid"],"next"])}
			if(association["idata"]&&!aq[id,"sent"])seq=channels[aq[id,"sid"],"mid",u]+0
			slot=pr_send_start(tx,id,size,now,probe,aq[id,"sid"],seq,!u,aq[id,"sent"]+size==aq[id,"size"])
			if(slot==-2){app_partial_sync();continue}
			if(slot<0)break
			if(association["idata"]||!aq[id,"sent"])app_schedule_sent(aq[id,"sid"])
			if(!association["idata"])aq["send-head"]=id
			if(!aq[id,"sent"]){
				aq[id,"unordered"]=u;aq[id,"seq"]=seq
				if(association["idata"])channels[aq[id,"sid"],"mid",u]=(seq+1)%4294967296
				else if(!aq[id,"control"]&&!u)channels[aq[id,"sid"],"next"]=(seq+1)%65536
			}
			pieces[slot,"message"]=id;pieces[slot,"offset"]=aq[id,"sent"]+0;pieces[slot,"size"]=size
			if(association["idata"])pieces[slot,"fsn"]=aq[id,"fsn"]++
			aq[id,"sent"]+=size
			if(aq[id,"sent"]==aq[id,"size"]){aq["send-head"]=(id+1)%128;aq["unsent"]--}
		}
		app_emit_slot(slot);batch++
	}
	app_reset_pump();return batch
}
function app_peer_init(){
	if(!(association["idata"]?sctp_isend_init(tx,first_tsn,association["window"],now):sctp_send_init(tx,first_tsn,association["window"],now)))return 0
	sctp_wfq_init(wq);channel_hb_init()
	rx["unordered"]=1;rx["pr"]=tx["pr"]=association["pr"]+0;return app_reset_init()
}
function app_tick(){if(tx["ready"]){if(pr_send_tick(tx,now)<0)exit 1;app_partial_sync();app_reset_tick();channel_hb_tick();channel_pmtu_tick()}}
function app_sack(p,n,at,    result,head,i,owners){
	for(i=0;i<tx["count"];i++)owners[i]=tx[(tx["head"]+i)%64,"message"]
	head=tx["head"];result=sctp_send_packet(tx,p,n,at,now)
	if(result==-2)return channel_abort()
	if(result<=0)return result
	for(i=0;i<tx["freed"];i++)app_queue_release((head+i)%64,owners[i])
	app_partial_sync()
	return 1
}
