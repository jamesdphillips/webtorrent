# Bound retained pairs before publishing a checklist. Reserve every matched component.
function ice_admit(s,p,q,c,v,limit,    i,list,component,groups,total,counts,minimum,keep,best,key,id,worst,selected,chosen,j,local_id,remote_id) {
	for(i=1;i<=v["n"];i++){
		list=v[i,"list"];component=v[i,"component"];counts[list]++;total++
		key=list SUBSEP component
		if(!(key in best)){groups++;minimum[list]++}
		if(ice_better(v,i,best[key]))best[key]=i
	}
	if(!total||groups>limit)return 0
	for(list in counts)keep[list]=counts[list]
	# Equal rounds of removal across checklists, stopping at each component's last pair.
	while(total>limit)for(list=1;list<=256&&total>limit;list++)if(keep[list]>minimum[list]){keep[list]--;total--}
	for(key in best){id=best[key];chosen[id]=1;selected[v[id,"list"],++selected[v[id,"list"],"n"]]=id}
	for(i=1;i<=v["n"];i++)if(!chosen[i]){
		list=v[i,"list"]
		if(selected[list,"n"]<keep[list])selected[list,++selected[list,"n"]]=i
		else{
			worst=0
			for(j=1;j<=selected[list,"n"];j++){
				id=selected[list,j]
				if(!chosen[id]&&(!worst||ice_better(v,selected[list,worst],id)))worst=j
			}
			if(worst&&ice_better(v,i,selected[list,worst]))selected[list,worst]=i
		}
	}
	# Publish in original order; priority comparison, not an AWK map's order, schedules work.
	for(list in keep)for(j=1;j<=selected[list,"n"];j++)chosen[selected[list,j]]=2
	for(i=1;i<=v["n"];i++)if(chosen[i]==2&&!ice_pair(s,p,v[i,"list"],v[i,"component"],v[i,"base"],v[i,"remote"],v[i,"foundation"],v[i,"local-priority"],v[i,"remote-priority"]))return 0
	for(local_id=1;local_id<=c["local","n"];local_id++)if(!ice_local(s,c["local",local_id,"address"],c["local",local_id,"priority"],c["local",local_id,"base"],c["local",local_id,"list"],c["local",local_id,"component"],c["local",local_id,"foundation"],c["local",local_id,"type"]))return 0
	for(remote_id=1;remote_id<=c["remote","n"];remote_id++)if(!ice_remote(s,c["remote",remote_id,"list"],c["remote",remote_id,"component"],c["remote",remote_id,"address"],c["remote",remote_id,"priority"],c["remote",remote_id,"foundation"],c["remote",remote_id,"type"]))return 0
	return ice_prepare(s,p,q,limit)
}
