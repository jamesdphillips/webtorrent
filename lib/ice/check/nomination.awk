function ice_enqueue(p,q,id,    list) {
	if(!q["queued",id]){list=p[id,"list"];q[list,++q["tail",list]]=id;q["queued",id]=1}
}
function ice_queue_remove(p,q,list,component,    i,id,kept) {
	for(i=q["head",list]+1;i<=q["tail",list];i++){
		id=q[list,i];delete q[list,i]
		if(p[id,"component"]==component)delete q["queued",id]
		else q[list,++kept]=id
	}
	q["head",list]=0;q["tail",list]=kept+0
}
function ice_status(s,p,    i,id,list,component,pending,valid,required,nominated,allvalid,complete,failed,lists) {
	for(i=1;i<=p["valid-n"];i++){
		id=p["valid-list",i]
		if(p[id,"generation"]==s["generation"]&&!p[id,"invalid"])valid[p[id,"list"],p[id,"component"]]=1
	}
	for(i=1;i<=p["n"];i++)if(p[i,"state"]=="Frozen"||p[i,"state"]=="Waiting"||p[i,"state"]=="In-Progress")pending[p[i,"list"]]++
	for(list=1;list<=s["lists"];list++){
		required=nominated=0;allvalid=1
		for(component=1;component<=s["components",list];component++)if(s["group",list,component]){
			required++;if(s["selected",list,component]!="")nominated++
			if(!valid[list,component])allvalid=0
		}
		if(!required)continue
		lists++
		if(s["list-forced",list]||(!pending[list]&&!allvalid)){s["list-state",list]="Failed";failed++}
		else if(nominated==required){s["list-state",list]="Completed";complete++}
		else s["list-state",list]=(!pending[list]&&allvalid?"Succeeded":"Running")
	}
	s["state"]=(failed?"Failed":lists&&lists==complete?"Completed":"Running")
}
function ice_select(s,p,q,t,id,    list,component,i,token,check,previous,best,valid) {
	if(p[id,"generation"]!=s["generation"]||p[id,"invalid"])return 0
	list=p[id,"list"];component=p[id,"component"]
	if(s["list-forced",list])return 0
	previous=s["selected",list,component]
	if(previous!=""&&s["role"]!="controlled")return previous==id
	p[id,"nominated"]=1;best=id
	if(s["role"]=="controlled"){
		for(i=1;i<=p["valid-n"];i++){
			valid=p["valid-list",i]
			if(p[valid,"list"]==list&&p[valid,"component"]==component&&p[valid,"nominated"]&&!p[valid,"invalid"]&&ice_better(p,valid,best))best=valid
		}
		# Accepted higher nominations must finish their triggered validation first.
		for(i=1;i<=p["n"];i++)if(p[i,"list"]==list&&p[i,"component"]==component&&p[i,"remote-nominate"]&&p[i,"state"]!~/^(Failed|Removed|Discarded)$/&&!p[p[i,"valid"],"nominated"]&&ice_better(p,i,best))return 1
	}
	s["selected",list,component]=best
	delete s["nominating",list,component]
	for(i=1;i<=p["n"];i++)if(p[i,"list"]==list&&p[i,"component"]==component){p[i,"state"]="Removed";p[i,"nominate"]="";p[i,"remote-nominate"]=""}
	ice_queue_remove(p,q,list,component)
	for(token=t["head"];token!="";token=t[token,"next"]){
		check=t[token,"pair"]
		if(p[check,"list"]==list&&p[check,"component"]==component)t[token,"canceled"]=1
	}
	ice_status(s,p)
	return 1
}
function ice_nominate(s,p,q,t,id,    list,component,checked,token) {
	if(s["role"]!="controlling"||p[id,"generation"]!=s["generation"]||p[id,"invalid"])return 0
	list=p[id,"list"];component=p[id,"component"];checked=p[id,"check"]
	if(s["list-state",list]=="Failed"||s["selected",list,component]!="")return 0
	if(s["nominating",list,component]!="")return s["nominating",list,component]==id
	s["nominating",list,component]=id;p[checked,"nominate"]=id
	token=p[checked,"current"]
	if((token SUBSEP "generation") in t)t[token,"canceled"]=1
	p[checked,"state"]="Waiting";ice_enqueue(p,q,checked)
	return 1
}
