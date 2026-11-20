BEGIN{
	scenario="ICE mapped candidates keep distinct bases and stream priorities"
	ice_reset(s,p,q,t,"controlling","8000000000000000",0,50)
	mapped=ice_endpoint(4,"0a000164",2498,0)
	privatebase=ice_endpoint(4,"c0a80164",3344,0)
	remote=ice_endpoint(4,"0a000165",5000,0)
	host=ice_local(s,mapped,2000,mapped,1,1)
	reflexive=ice_local(s,mapped,1000,privatebase,1,1)
	check(host!=reflexive&&s["local-count"]==2,"identical mapped addresses with different bases are not redundant")
	a=ice_pair(s,p,1,1,privatebase,remote,"private",1000,900)
	b=ice_pair(s,p,1,1,mapped,remote,"host",2000,900)
	ice_prepare(s,p,q,100);ice_trigger(s,p,q,t,a,0)
	token=ice_test_send(0);nonce=wire_nonce
	for(key in reply)delete reply[key]
	reply["code"]=0;reply["family"]=4;reply["address"]="0a000164";reply["port"]=2498
	check(ice_deliver(s,p,q,t,nonce,remote,privatebase,reply,10)==1,"mapped response matches a known candidate")
	valid=p[a,"valid"]
	check(p[valid,"candidate"]==host&&p[valid,"base"]==mapped&&p[valid,"local-priority"]==2000,"known mapped candidate retains its own base and signaled priority")
	check(p[a,"state"]=="Succeeded"&&p[b,"state"]=="Succeeded","checked pair and distinct matching valid pair both succeed")
	ice_reset(s,p,q,t,"controlling","8000000000000000",0,50)
	local=ice_endpoint(4,"7f000001",11111,0);remote=ice_endpoint(4,"7f000001",22221,0)
	ice_local(s,local,1000,local,1,1);ice_local(s,local,500,local,2,1)
	ice_pair(s,p,1,1,local,remote,"one",1000,900);ice_pair(s,p,2,1,local,remote,"two",500,400)
	ice_prepare(s,p,q,100);token=ice_test_send(0);nonce=wire_nonce
	ice_test_reply(11111);ice_deliver(s,p,q,t,nonce,remote,local,reply,10)
	first=p[1,"valid"];token=ice_test_send(50);nonce=wire_nonce
	ice_deliver(s,p,q,t,nonce,remote,local,reply,60)
	check(p[first,"local-priority"]==1000&&p[p[2,"valid"],"local-priority"]==500,"same endpoint retains each stream's candidate priority")
	ice_reset(s,p,q,t,"controlling","8000000000000000",0,50)
	local=ice_endpoint(6,"fe800000000000000000000000000001",11111,2)
	remote=ice_endpoint(6,"fe800000000000000000000000000002",22221,2)
	ice_local(s,local,1000,local,1,1);ice_pair(s,p,1,1,local,remote,"link",1000,900)
	ice_prepare(s,p,q,100);token=ice_next(s,p,q,t,0);nonce=sprintf("%024x",++wire_serial)
	check(ice_bind(s,p,t,token,nonce,local,remote,1845494271,0,2),"bind the IPv6 interface scope")
	for(key in reply)delete reply[key]
	reply["code"]=0;reply["family"]=6;reply["address"]="fe800000000000000000000000000001";reply["port"]=11111
	check(ice_deliver(s,p,q,t,nonce,remote,local,reply,10)==1,"scoped link-local mapped response")
	check(p[p[1,"valid"],"local"]==local&&p[p[1,"valid"],"base"]==local,"mapped link-local address keeps the local interface scope")
}
