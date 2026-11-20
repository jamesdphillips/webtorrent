BEGIN{
	scenario="ICE response correlation, peer reflexive mapping and role recovery"
	ice_test_start("controlling",1);token=ice_test_send(0);nonce=wire_nonce
	ice_test_reply(33333)
	check(ice_deliver(s,p,q,t,nonce,remotes[1],locals[1],reply,10)==1,"correlated success")
	valid=p[1,"valid"];mapped=ice_endpoint(4,"7f000001",33333,0)
	check(p[valid,"local"]==mapped&&p[valid,"base"]==locals[1]&&p[valid,"local-priority"]==1845494271,"new peer-reflexive mapped address retains its sending base and request priority")
	check(p[1,"state"]=="Succeeded"&&s["state"]=="Running"&&!t["live"],"valid path needs nomination before completion")
	before=count_keys(t)
	for(i=1;i<=500;i++)check(!ice_deliver(s,p,q,t,sprintf("%024x",i+1000),remotes[1],locals[1],reply,20),"unknown wire transaction ignored")
	check(count_keys(t)==before,"unknown responses do not allocate transaction entries")
	check(!ice_deliver(s,p,q,t,nonce,remotes[1],locals[1],reply,20),"completed response cannot replay")
	ice_test_start("controlling",1);token=ice_test_send(0);nonce=wire_nonce
	ice_test_reply(11111)
	check(ice_deliver(s,p,q,t,nonce,remotes[1] "x",locals[1],reply,10)==-1&&p[1,"state"]=="Failed","non-symmetric source fails the pair")
	ice_test_start("controlling",1);token=ice_test_send(0);nonce=wire_nonce
	check(ice_deliver(s,p,q,t,nonce,remotes[1],locals[1] "x",reply,10)==-1&&p[1,"state"]=="Failed","non-symmetric destination fails the pair")
	ice_test_start("controlling",1);token=ice_test_send(0);nonce=wire_nonce
	check(ice_restart(s,p,q,t,"newU","0000000000000000000002",1,50),"restart credentials")
	before=count_keys(t)
	check(!ice_deliver(s,p,q,t,nonce,remotes[1],locals[1],reply,10)&&count_keys(t)==before,"old-generation response cannot enter fresh state")
	ice_test_start("controlling",1);token=ice_test_send(0);nonce=wire_nonce
	reply["code"]=487
	check(!ice_deliver(s,p,q,t,nonce,remotes[1],locals[1],reply,10,"8000000000000000")&&t["live"]==1,"487 requires a changed tiebreaker")
	check(ice_deliver(s,p,q,t,nonce,remotes[1],locals[1],reply,10,"0000000000000001")==487&&s["role"]=="controlled"&&p[1,"state"]=="Waiting","487 switches the sent role and queues a new check")
	token=ice_test_send(50)
	check(t[token,"role"]=="controlled"&&wire_nonce!=nonce,"role retry is a new transaction")
}
