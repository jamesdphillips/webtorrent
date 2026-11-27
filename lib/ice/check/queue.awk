# Authenticated inbound checks queue work. Canceled transactions remain correlatable.
function ice_trigger(s,p,q,t,id,nominate,    token,list) {
	if(id<1||id>p["n"]||id!=int(id)||p[id,"state"]=="Discarded"||(nominate!=0&&nominate!=1))return 0
	if(p[id,"state"]=="Removed")return !nominate||(s["role"]=="controlled"&&p[id,"valid"]!=""&&ice_select(s,p,q,t,p[id,"valid"]))
	if(nominate){
		if(s["role"]!="controlled")return 0
		p[id,"remote-nominate"]=1
	}
	if(p[id,"state"]=="Succeeded")return !nominate||ice_select(s,p,q,t,p[id,"valid"])
	if(p[id,"state"]=="In-Progress"){
		token=p[id,"current"]
		if(t[token,"generation"]==s["generation"]&&!t[token,"done"])t[token,"canceled"]=1
	}
	p[id,"state"]="Waiting"
	ice_enqueue(p,q,id)
	return 1
}
function ice_thaw(s,p,list,    i,j,f,active,best) {
	for(i=1;i<=p["n"];i++)if(p[i,"list"]==list&&p[i,"state"]=="Frozen"&&p[i,"tcp"]!="passive"){
		f=p[i,"foundation"];active=0
		for(j=1;j<=p["n"];j++)if(p[j,"foundation"]==f&&(p[j,"state"]=="Waiting"||p[j,"state"]=="In-Progress")){active=1;break}
		if(!active&&ice_better(p,i,best[f]))best[f]=i
	}
	for(f in best)p[best[f],"state"]="Waiting"
}
function ice_next(s,p,q,t,now,    step,list,id,i,waiting,best,token,rto) {
	if(!s["prepared"]||now<s["clock"]||now>9007199254740991||now!=int(now))return ""
	s["clock"]=now
	if(now<s["due"]||now<s["pace"]||!s["lists"]||t["live"]>=(s["tx-limit"]?s["tx-limit"]:256))return ""
	for(step=1;step<=s["lists"];step++){
		list=(s["cursor"]+step-1)%s["lists"]+1
		if(s["list-state",list]=="Completed"||s["list-state",list]=="Failed")continue
		id=0
		while(q["head",list]<q["tail",list]){
			id=q[list,++q["head",list]];delete q[list,q["head",list]];delete q["queued",id]
			if(p[id,"state"]!="Discarded"&&p[id,"state"]!="Removed")break
			id=0
		}
		if(!id){
			best=0
			for(i=1;i<=p["n"];i++)if(p[i,"list"]==list&&p[i,"state"]=="Waiting"&&p[i,"tcp"]!="passive"&&ice_better(p,i,best))best=i
			if(!best){
				ice_thaw(s,p,list)
				for(i=1;i<=p["n"];i++)if(p[i,"list"]==list&&p[i,"state"]=="Waiting"&&p[i,"tcp"]!="passive"&&ice_better(p,i,best))best=i
			}
			id=best
		}
		if(id)break
	}
	if(!id)return ""
	for(i=1;i<=p["n"];i++)if(p[i,"state"]=="Waiting"||p[i,"state"]=="In-Progress")waiting++
	if(p[id,"state"]!="Waiting"&&p[id,"state"]!="In-Progress")waiting++
	rto=s["ta"]*s["checks"]*waiting;if(rto<500)rto=500
	if(now+s["ta"]>9007199254740991||now+rto>9007199254740991)return ""
	token=ice_tx_new(s,p,t,id,now,rto);if(token=="")return ""
	s["cursor"]=list;s["due"]=now+s["ta"];s["pace"]=now+5
	p[id,"state"]="In-Progress";p[id,"current"]=token
	return token
}
