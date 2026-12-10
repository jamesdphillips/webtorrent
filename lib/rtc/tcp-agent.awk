# Only the process owning a native socket may report these lifecycle events.
$1=="tcp-open"{
	if(NF!=5||!(ice_net_key($4,$3) in owned)&&!(ice_net_key($4,$3) in stage_owned)||!ice_tcp_open(k,$2,$3,$4,$5)){answer("INVALID");next}
	answer("TCP-OPEN " ice_tcp_id($2));next
}
$1=="tcp-ready"{
	answer(NF==3&&ice_tcp_ready(k,$2,$3)?"TCP-READY " ice_tcp_id($2):"INVALID");next
}
$1=="tcp-lost"{
	connection=ice_tcp_id($3)
	array_clear(lost_accept)
	for(key in accepted)if("x"p[accepted[key],"connection"]=="x"connection)lost_accept[key]=1
	if(NF==3&&ice_tcp_lost(s,p,q,t,k,connection,$2,cs,ct)){
		# A dead socket cannot retain the single live nomination for a component.
		for(key in lost_accept)delete accepted[key]
		answer("TCP-CLOSED " connection)
	}else answer("INVALID")
	next
}
$1=="tcp-stage-request"||$1=="tcp-receive"||$1=="tcp-old-receive"||$1=="tcp-request"||$1=="tcp-old-request"{
	connection=ice_tcp_id($3)
	if(NF!=5||!((connection SUBSEP "tcp") in k)||k[connection,"source"]==""){answer("IGNORE");next}
	if($1=="tcp-receive")agent_receive($2,k[connection,"peer"],k[connection,"source"],$4,$5,connection)
	else if($1=="tcp-old-receive")agent_old_receive($2,k[connection,"peer"],k[connection,"source"],$4,connection)
	else if($1=="tcp-old-request")agent_old_request($2,k[connection,"peer"],k[connection,"source"],$5,connection)
	else{
		base=($4=="so"?k[connection,"source"]:k[connection,"base"])
		if(!ice_tcp_bound(k,connection,$4,base,k[connection,"source"],k[connection,"peer"])){answer("IGNORE");next}
		if($1=="tcp-stage-request")agent_staged($2,k[connection,"peer"],base,$5,$4,connection)
		else agent_incoming($2,k[connection,"peer"],base,$5,$4,connection)
	}
	next
}
