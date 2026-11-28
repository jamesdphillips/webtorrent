function ice_local(s,address,priority,base,list,component,foundation,type,tcp,    key,id) {
	if(!ice_tcp_type(tcp)||address!~/^[!-~]+$/||base!~/^[!-~]+$/||priority<1||priority>2147483647||priority!=int(priority))return 0
	if(list<0||list>256||list!=int(list)||component<0||component>256||component!=int(component)||(!list)!=(!component))return 0
	list+=0;component+=0
	key=ice_net_key(list SUBSEP component SUBSEP address SUBSEP base,tcp);id=s["local-key",key]
	if(!id&&s["local-count"]>=256)return 0
	foundation=ice_local_foundation(s,base,type,foundation,tcp);if(foundation=="")return 0
	if(!id){
		if(s["local-count"]>=256)return 0
		id=++s["local-count"];s["local-key",key]=id
		s["local",id,"address"]=address;s["local",id,"base"]=base;s["local",id,"tcp"]=tcp
		s["local",id,"list"]=list+0;s["local",id,"component"]=component+0
	}else if(s["local",id,"priority"]>=priority)return id
	s["local",id,"priority"]=priority
	s["local",id,"foundation"]=foundation;s["local",id,"type"]=type
	return id
}
function ice_local_match(s,address,list,component,tcp,    i,best,exact,bestexact) {
	for(i=1;i<=s["local-count"];i++)if("x"s["local",i,"address"]=="x"address&&"x"s["local",i,"tcp"]=="x"tcp){
		exact=(s["local",i,"list"]==list&&s["local",i,"component"]==component)
		if(!exact&&s["local",i,"list"])continue
		if(!best||exact>bestexact||(exact==bestexact&&s["local",i,"priority"]>s["local",best,"priority"])){best=i;bestexact=exact}
	}
	return best+0
}
function ice_endpoint(family,address,port,scope) {
	if((family!=4&&family!=6)||length(address)!=(family==4?8:32)||address!~/^[0-9a-fA-F]+$/||port<1||port>65535||port!=int(port)||scope<0||scope>4294967295||scope!=int(scope)||(family==4&&scope))return ""
	return sprintf("%d:%s:%d:%.0f",family,tolower(address),port,scope)
}
function ice_valid(s,p,t,token,mapped,    checked,list,component,key,id,priority,other,i,candidate,base,tcp) {
	checked=t[token,"pair"];list=p[checked,"list"];component=p[checked,"component"];tcp=p[checked,"tcp"]
	candidate=ice_local_match(s,mapped,list,component,tcp)
	if(!candidate){
		priority=("x"mapped=="x"t[token,"source"]?p[checked,"local-priority"]:t[token,"priority"])
		candidate=ice_local(s,mapped,priority,t[token,"source"],list,component,"","prflx",tcp)
		if(!candidate)return ""
	}
	priority=s["local",candidate,"priority"];base=s["local",candidate,"base"]
	key=ice_net_key(list SUBSEP component SUBSEP candidate SUBSEP t[token,"destination"],tcp)
	if(tcp!="")key=key SUBSEP t[token,"connection"]
	id=p["valid-key",key]
	if(id==""){
		if(p["valid-n"]>=4096)return ""
		id="v"++p["valid-n"];p["valid-list",p["valid-n"]]=id;p["valid-key",key]=id
	}
	p[id,"generation"]=s["generation"];p[id,"list"]=list;p[id,"component"]=component
	p[id,"local"]=mapped;p[id,"remote"]=t[token,"destination"];p[id,"base"]=base;p[id,"candidate"]=candidate;p[id,"tcp"]=tcp;p[id,"connection"]=t[token,"connection"]
	p[id,"local-priority"]=priority;p[id,"remote-priority"]=p[checked,"remote-priority"]
	p[id,"check"]=checked;p[id,"invalid"]=0
	ice_priority(s,p,id)
	p[checked,"valid"]=id
	if(p[checked,"state"]!="Removed")p[checked,"state"]="Succeeded"
	other=0
	if("x"mapped=="x"base)other=p["key",ice_net_key(list SUBSEP component SUBSEP base SUBSEP t[token,"destination"],tcp)]
	if(other){p[other,"valid"]=id;if(p[other,"state"]!="Removed")p[other,"state"]="Succeeded"}
	for(i=1;i<=p["n"];i++)if(p[i,"state"]=="Frozen"&&(p[i,"foundation"]==p[checked,"foundation"]||(other&&p[i,"foundation"]==p[other,"foundation"])))p[i,"state"]="Waiting"
	return id
}
