function app_schedule(    i,id,sid,size,weight,seen){
	for(i=0;i<aq["count"];i++){
		id=(aq["head"]+i)%128;sid=aq[id,"sid"]
		if(aq[id,"cancelled"]||aq[id,"sent"]>=aq[id,"size"]||(sid in seen))continue
		seen[sid]=1;size=aq[id,"size"]-aq[id,"sent"];if(association["idata"]&&size>tx["payload"])size=tx["payload"]
		if(association["idata"]&&tx["window"]&&size>tx["window"])size=tx["window"]
		if(!(sid in wq)||schedule[sid,"id"]!=id||schedule[sid,"size"]!=size){
			sctp_wfq_cancel(wq,sid);weight=channels[sid,"priority"]+0;if(!weight)weight=1
			if(!sctp_wfq_offer(wq,sid,size,weight))exit 1
			schedule[sid,"id"]=id;schedule[sid,"size"]=size
		}
	}
	for(sid in wq)if(sid~/^[0-9]+$/&&!(sid in seen)){
		sctp_wfq_cancel(wq,sid);delete schedule[sid,"id"];delete schedule[sid,"size"]
	}
	sid=sctp_wfq_pick(wq);return sid<0?-1:schedule[sid,"id"]
}
function app_schedule_sent(sid){
	if(!sctp_wfq_sent(wq,sid))exit 1
	delete schedule[sid,"id"];delete schedule[sid,"size"]
}
