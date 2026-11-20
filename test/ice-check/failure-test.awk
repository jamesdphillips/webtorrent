BEGIN{
	scenario="ICE nomination failure, selected-path cleanup and role-conflict recovery"
	ice_test_start("controlling",1);token=ice_test_send(0);nonce=wire_nonce
	ice_test_reply(11111);ice_deliver(s,p,q,t,nonce,remotes[1],locals[1],reply,10)
	valid=p[1,"valid"];ice_nominate(s,p,q,t,valid);token=ice_test_send(50);nonce=wire_nonce
	reply["code"]=400
	check(ice_deliver(s,p,q,t,nonce,remotes[1],locals[1],reply,60)==-1&&p[valid,"invalid"]&&s["state"]=="Failed","failed nomination invalidates the pair and fails its checklist")
	ice_test_start("controlling",1);token=ice_test_send(0);nonce=wire_nonce
	ice_test_reply(11111);ice_deliver(s,p,q,t,nonce,remotes[1],locals[1],reply,10)
	valid=p[1,"valid"];ice_nominate(s,p,q,t,valid);token=ice_test_send(50);nonce=wire_nonce
	reply["code"]=487
	check(ice_deliver(s,p,q,t,nonce,remotes[1],locals[1],reply,60,"0000000000000001")==487&&!p[valid,"invalid"],"recoverable role conflict preserves the valid path")
	token=ice_test_send(100);nonce=wire_nonce
	check(t[token,"role"]=="controlled"&&t[token,"nominate"]=="","role retry cannot reuse a controlling nomination")
	ice_test_reply(11111);ice_deliver(s,p,q,t,nonce,remotes[1],locals[1],reply,110)
	check(s["selected",1,1]==""&&ice_trigger(s,p,q,t,1,1)&&s["state"]=="Completed","controlled peer can accept nomination after role recovery")
	ice_test_start("controlling",1)
	other=ice_endpoint(4,"7f000001",11112,0)
	ice_local(s,other,800,other)
	alt=ice_pair(s,p,1,1,other,remotes[1],"alternate",800,900)
	# Rebuild only this fixture's initial candidate set, before any check is sent.
	ice_prepare(s,p,q,100)
	token=ice_test_send(0);nonce=wire_nonce
	ice_test_reply(11111);ice_deliver(s,p,q,t,nonce,remotes[1],locals[1],reply,10)
	valid=p[1,"valid"];alternate=ice_test_send(50)
	check(t[alternate,"pair"]==alt,"alternate check is outstanding")
	ice_nominate(s,p,q,t,valid);token=ice_test_send(100);nonce=wire_nonce
	ice_trigger(s,p,q,t,alt,0)
	ice_test_reply(11111);ice_deliver(s,p,q,t,nonce,remotes[1],locals[1],reply,110)
	check(t[alternate,"canceled"]&&p[alt,"state"]=="Removed"&&!q["tail",1],"selection cancels alternate work and removes queued entries")
	ice_tick(s,p,t,t[alternate,"expires"])
	check(!t["live"]&&s["state"]=="Completed"&&s["selected",1,1]==valid,"expired alternate cannot fail the selected component")
	ice_test_start("controlling",1);token=ice_test_send(0);nonce=wire_nonce
	ice_test_reply(11111);ice_deliver(s,p,q,t,nonce,remotes[1],locals[1],reply,10)
	valid=p[1,"valid"];ice_nominate(s,p,q,t,valid);token=ice_test_send(50)
	split("550 1550 3550 7550 15550 31550",due)
	for(i=1;i<=6;i++)check(ice_tick(s,p,t,due[i])==token,"nomination retransmission")
	ice_tick(s,p,t,39550)
	check(p[valid,"invalid"]&&s["state"]=="Failed"&&!t["live"],"nomination timeout invalidates the valid path and fails its checklist")
	ice_test_start("controlling",1);token=ice_test_send(0);nonce=wire_nonce
	ice_test_reply(11111);ice_deliver(s,p,q,t,nonce,remotes[1],locals[1],reply,10)
	valid=p[1,"valid"];ice_nominate(s,p,q,t,valid);old=ice_test_send(50);oldnonce=wire_nonce
	ice_trigger(s,p,q,t,1,0);token=ice_test_send(100);nonce=wire_nonce
	reply["code"]=400;ice_deliver(s,p,q,t,nonce,remotes[1],locals[1],reply,110)
	ice_test_reply(11111);ice_deliver(s,p,q,t,oldnonce,remotes[1],locals[1],reply,120)
	check(s["state"]=="Failed"&&s["selected",1,1]=="","late canceled nomination success cannot select after terminal nomination failure")
}
