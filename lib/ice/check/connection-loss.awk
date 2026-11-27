# An owner reports loss; invalidate that socket without disturbing another transport.
function ice_tcp_lost(s,p,q,t,k,serial,now,cs,ct,    token,next_token,i,id,list,component,reopen,kept) {
	serial=ice_tcp_id(serial)
	if(!((serial SUBSEP "tcp") in k)||now<s["clock"]||now>9007199254740991||now!=int(now))return 0
	if(!ice_tcp_close(k,serial))return 0
	s["clock"]=now
	if("x"cs["connection"]=="x"serial&&cs["state"]=="active"){array_clear(ct);cs["state"]=(now>=cs["expires"]?"expired":"closed");if(now>cs["clock"])cs["clock"]=now}
	for(token=t["head"];token!="";token=next_token){
		next_token=t[token,"next"]
		if("x"t[token,"connection"]=="x"serial)ice_tx_drop(t,token)
	}
	for(i=1;i<=p["valid-n"];i++){
		id=p["valid-list",i]
		if("x"p[id,"connection"]!="x"serial)continue
		p[id,"invalid"]=1;p[id,"nominated"]=0
		list=p[id,"list"];component=p[id,"component"]
		if(s["selected",list,component]==id){
			delete s["selected",list,component];delete s["nominating",list,component]
			reopen[p[id,"check"]]=1
		}
	}
	for(list=1;list<=s["lists"];list++){
		kept=0
		for(i=q["head",list]+1;i<=q["tail",list];i++){
			id=q[list,i];delete q[list,i]
			if("x"p[id,"connection"]=="x"serial)delete q["queued",id]
			else q[list,++kept]=id
		}
		q["head",list]=0;q["tail",list]=kept
	}
	for(id=1;id<=p["n"];id++)if("x"p[id,"connection"]=="x"serial){
		p[id,"state"]="Failed";p[id,"connection"]="";p[id,"current"]=""
		p[id,"nominate"]="";p[id,"remote-nominate"]=""
		if(reopen[id]){
			p[id,"state"]=(p[id,"tcp"]=="passive"?"Frozen":"Waiting")
			if(p[id,"tcp"]!="passive")ice_enqueue(p,q,id)
		}
	}
	ice_status(s,p);return 1
}
