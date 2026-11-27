BEGIN{
 scenario="ICE TCP retained connection restart prototype"
 logical=ice_endpoint(4,"7f000001",9,0);source=ice_endpoint(4,"7f000001",44555,0);peer=ice_endpoint(4,"7f000001",6881,0)
 check(ice_tcp_open(k,1,"active",logical,peer)&&ice_tcp_ready(k,1,source),"existing owned active connection")
 check(ice_tcp_bound(k,1,"active",logical,source,peer),"old generation retains its original role and candidate binding")
 check(ice_tcp_bound(k,1,"so",source,source,peer),"new SO candidate may reuse the exact established five-tuple")
 wrong=ice_endpoint(4,"7f000001",44556,0)
 check(!ice_tcp_bound(k,1,"so",wrong,source,peer),"changed source port cannot reuse the connection")
 check(!ice_tcp_bound(k,1,"so",source,source,wrong),"changed peer cannot reuse the connection")
 check(!ice_tcp_bound(k,1,"passive",source,source,peer),"arbitrary role change cannot reuse the connection")
 ice_reset(s,p,q,t,"controlling","8000000000000000",0,50)
 ice_credentials(s,"oldU","0000000000000000000001")
 check(ice_restart(s,p,q,t,"newU","0000000000000000000002",10,50,""),"restart the ICE generation")
 check(k[1,"tcp"]=="active"&&k[1,"base"]==logical&&k[1,"source"]==source,"restart does not mutate old ownership metadata")
 ice_candidate(c,"local",1,1,source,source,1000,"soL","host","so")
 ice_candidate(c,"remote",1,1,peer,peer,1000,"soR","host","so")
 check(ice_form(s,p,q,c,100),"form the new SO pair")
 token=ice_next(s,p,q,t,10);id=t[token,"pair"];nonce="000000000000000000000001"
 check(ice_bind(s,p,t,token,nonce,source,peer,1000,10,0,1,k),"check uses the retained socket")
 reply["code"]=0;reply["family"]=4;reply["address"]="7f000001";reply["port"]=44555
 check(ice_deliver(s,p,q,t,nonce,peer,source,reply,11,"",1,k)==1,"new generation validates on that connection")
 check(ice_nominate(s,p,q,t,p[id,"valid"]),"regular nomination")
 token=ice_next(s,p,q,t,60);nonce="000000000000000000000002"
 check(ice_bind(s,p,t,token,nonce,source,peer,1000,60,0,1,k),"nomination stays on the retained socket")
 check(ice_deliver(s,p,q,t,nonce,peer,source,reply,61,"",1,k)==1&&s["state"]=="Completed","fresh generation selects the validated path")
 check(p[s["selected",1,1],"connection"]==1&&k["live"]==1&&k["last"]==1,"no new connection was opened")
 check(ice_tcp_bound(k,1,"active",logical,source,peer),"previous-generation ownership still matches until adapter retirement")
}
