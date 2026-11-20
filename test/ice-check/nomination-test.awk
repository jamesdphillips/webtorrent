BEGIN{
	scenario="ICE valid lists, regular nomination, selection and canceled response handling"
	ice_test_start("controlling",1);token=ice_test_send(0);nonce=wire_nonce
	ice_test_reply(11111);ice_deliver(s,p,q,t,nonce,remotes[1],locals[1],reply,10)
	valid=p[1,"valid"]
	check(ice_nominate(s,p,q,t,valid),"controlling agent queues regular nomination")
	token=ice_test_send(50);nonce=wire_nonce
	check(t[token,"nominate"]==valid&&s["selected",1,1]=="","nomination needs its own successful check")
	check(ice_deliver(s,p,q,t,nonce,remotes[1],locals[1],reply,60)==1&&s["selected",1,1]==valid&&s["state"]=="Completed","successful nomination selects the valid path")
	check(p[1,"state"]=="Removed"&&!q["tail",1]&&!t["live"],"selected component is removed from ordinary and triggered checks")
	check(!ice_nominate(s,p,q,t,valid)&&ice_next(s,p,q,t,100)=="","completed component cannot be nominated again")
	ice_test_start("controlled",1);old=ice_test_send(0);oldnonce=wire_nonce
	check(ice_trigger(s,p,q,t,1,1)&&t[old,"canceled"],"received nomination cancels an outstanding check")
	ice_test_reply(11111)
	check(ice_deliver(s,p,q,t,oldnonce,remotes[1],locals[1],reply,10)==1&&s["selected",1,1]=="","canceled success creates a valid path but cannot acknowledge a later nomination")
	token=ice_test_send(50);nonce=wire_nonce
	check(t[token,"remote-nominate"],"triggered check retains remote nomination")
	check(ice_deliver(s,p,q,t,nonce,remotes[1],locals[1],reply,60)==1&&s["state"]=="Completed","controlled agent selects only after the triggered success")
	ice_test_start("controlling",2);token=ice_test_send(0);nonce=wire_nonce
	ice_test_reply(11111);ice_deliver(s,p,q,t,nonce,remotes[1],locals[1],reply,10)
	ice_nominate(s,p,q,t,p[1,"valid"]);token=ice_test_send(50);nonce=wire_nonce
	ice_deliver(s,p,q,t,nonce,remotes[1],locals[1],reply,60)
	check(s["state"]=="Running"&&s["selected",1,1]!=""&&s["selected",1,2]=="","one nominated component does not complete a two-component stream")
	token=ice_test_send(100);nonce=wire_nonce;check(t[token,"pair"]==2,"second component remains schedulable")
	ice_test_reply(11112);ice_deliver(s,p,q,t,nonce,remotes[2],locals[2],reply,110)
	ice_nominate(s,p,q,t,p[2,"valid"]);token=ice_test_send(150);nonce=wire_nonce
	ice_deliver(s,p,q,t,nonce,remotes[2],locals[2],reply,160)
	check(s["state"]=="Completed"&&s["selected",1,2]!="","all components nominated completes the session")
}
