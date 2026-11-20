function setup(    id) {
	ice_reset(s,p,q,t,"controlling","8000000000000000",0,50)
	id=ice_pair(s,p,1,1,"local","remote","f",100,90)
	ice_prepare(s,p,q,100)
	return id
}
BEGIN{
	scenario="STUN retry timeline, endpoint binding, cancellation and transaction collection"
	id=setup();token=ice_next(s,p,q,t,0)
	check(ice_bind(s,p,t,token,"000000000000000000000001","local","remote",1845494271,0),"bind wire identity and symmetric endpoints")
	check(!ice_bind(s,p,t,token,"000000000000000000000002","local","remote",1845494271,0),"binding cannot change a sent transaction")
	check(t[token,"expires"]==39500,"published default transaction lifetime")
	split("500 1500 3500 7500 15500 31500",times)
	for(i=1;i<=6;i++){
		check(ice_tick(s,p,t,times[i]-1)=="","do not retry early")
		check(ice_tick(s,p,t,times[i])==token,"published RFC retry instant")
	}
	check(t[token,"count"]==7&&ice_tick(s,p,t,39499)=="","seven total sends then final response wait")
	check(ice_tick(s,p,t,39500)==""&&p[id,"state"]=="Failed"&&!t["live"],"expiry fails the active pair and collects the transaction")
	for(key in t)entries++
	check(entries==2,"no transaction history remains after expiry")
	id=setup();token=ice_next(s,p,q,t,0)
	check(!ice_bind(s,p,t,token,"bad","local","remote",1845494271,0),"reject malformed wire ID")
	check(!ice_bind(s,p,t,token,"000000000000000000000001","other","remote",1845494271,0),"source matches the selected base")
	check(!ice_bind(s,p,t,token,"000000000000000000000001","local","other",1845494271,0),"destination matches the selected remote")
	ice_bind(s,p,t,token,"000000000000000000000001","local","remote",1845494271,0)
	ice_trigger(s,p,q,t,id,0)
	check(ice_tick(s,p,t,500)==""&&t[token,"count"]==1,"canceled requests are not retransmitted")
	check(ice_tick(s,p,t,39500)==""&&p[id,"state"]=="Waiting"&&!t["live"],"canceled expiry does not fail the candidate pair")
	id=setup();token=ice_next(s,p,q,t,0)
	ice_bind(s,p,t,token,"000000000000000000000001","local","remote",1845494271,0)
	check(ice_tick(s,p,t,1000)==token&&t[token,"due"]==2000,"late timer uses actual retransmission time")
	check(t[token,"expires"]==40000,"late retransmission retains the full final response wait")
	id=setup();ice_transaction_limit(s,1);token=ice_next(s,p,q,t,0)
	ice_bind(s,p,t,token,"000000000000000000000001","local","remote",1845494271,0)
	ice_trigger(s,p,q,t,id,0)
	check(ice_next(s,p,q,t,50)==""&&q["tail",1]-q["head",1]==1,"live-transaction bound preserves queued work")
	ice_tick(s,p,t,39500)
	check(ice_next(s,p,q,t,39500)!=""&&q["tail",1]==q["head",1],"expired cancellation releases capacity for queued work")
}
