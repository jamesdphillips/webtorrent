BEGIN{
	scenario="ICE wire attribute bounds and required error metadata"
	transaction="b7e7a701bc34d686fa87dfae"
	for(i=1;i<=256;i++)left=left "a"
	for(i=1;i<=251;i++)right=right "b"
	n=ice_stun_request(b,transaction,left ":" right,"controlled","fffffffffffffffe",1845494271,0)
	check(n>0&&stun_layout(b,n,a),"508-byte username can be sent")
	check(!ice_stun_request(r,transaction,left ":" right "b","controlled","fffffffffffffffe",1845494271,0),"509-byte username cannot be sent")
	check(!ice_stun_request(r,transaction,"serv:clnt","controlled","fffffffffffffffe",1845494271,1),"controlled role cannot nominate")
	check(!ice_stun_request(r,"bad","serv:clnt","controlled","fffffffffffffffe",1845494271,0),"transaction is exactly 96 bits")
	check(!ice_stun_request(r,transaction,"serv:clnt","controlled","invalid",1845494271,0),"tiebreaker is exactly 64 bits")
	unknown["n"]=1;unknown[1]=16384
	count=ice_stun_response(r,b,n,420,"",0,unknown)
	check(count>0&&stun_layout(r,count,a)&&a[10]&&be_get(r,a[10]+2,2)==2&&be_get(r,a[10]+4,2)==16384,"420 names the unknown attribute")
	check(ice_response_fields(r,count,a,out,transaction)&&out["code"]==420,"correlated error code decodes")
	check(!(6 in a),"response omits username")
	delete unknown["n"]
	check(!ice_stun_response(r,b,n,420,"",0,unknown),"420 requires an unknown-attribute list")
}
