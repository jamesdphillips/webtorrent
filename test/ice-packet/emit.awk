BEGIN{
	if(kind=="request")n=ice_stun_request(r,transaction,username,role,tie,priority,nominate)
	if(!n)exit 1
	for(i=1;i<=n;i++)printf "%c",r[i]
}
