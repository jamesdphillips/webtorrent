BEGIN{
 scenario="ICE TCP reliable deadlines and ownership bounds"
 logical=ice_endpoint(4,"7f000001",9,0);source=ice_endpoint(4,"7f000001",44555,0);peer=ice_endpoint(4,"7f000001",6881,0)
 nonce="000000000000000000000001";udp_nonce="000000000000000000000002"
 reply["code"]=0;reply["family"]=4;reply["address"]="7f000001";reply["port"]=44555
 check(ice_tcp_open(k,2,"active",logical,peer)&&ice_tcp_ready(k,2,source),"own a ready socket")
 ice_reset(s,p,q,t,"controlling","8000000000000000",0,50)
 check(k[2,"source"]==source,"owned socket registry survives an ICE generation reset")
 ice_local(s,logical,2000,logical,1,1,"active","host","active")
 tcp=ice_pair(s,p,1,1,logical,peer,"tcp",2000,2000,"active");ice_prepare(s,p,q,100)
 token=ice_next(s,p,q,t,0);check(ice_bind(s,p,t,token,nonce,source,peer,1000,0,0,2,k),"fresh-generation check binds retained socket")
 for(now=500;now<39500;now+=500)check(ice_tick(s,p,t,now)==""&&t[token,"count"]==1,"TCP never retransmits STUN")
 check(!ice_tick(s,p,t,39500)&&p[tcp,"state"]=="Failed"&&t["live"]==0,"reliable deadline expires and collects transaction")
 check(!ice_tcp_timeout(s,0)&&!ice_tcp_timeout(s,1.5)&&ice_tcp_timeout(s,12000),"reliable deadline is configurable with integer bounds")
 ice_reset(s,p,q,t,"controlling","8000000000000000",40000,50)
 ice_tcp_timeout(s,12000)
 ice_local(s,logical,2000,logical,1,1,"active","host","active")
 tcp=ice_pair(s,p,1,1,logical,peer,"tcp",2000,2000,"active")
 ice_prepare(s,p,q,100);token=ice_next(s,p,q,t,40000)
 check(t[token,"expires"]==52000&&t[token,"due"]==52000,"configured TCP timeout controls the next transaction")
 check(ice_tcp_open(k,3,"active",logical,peer)&&ice_tcp_ready(k,3,source),"reserve a second socket on the same tuple")
 check(ice_bind(s,p,t,token,udp_nonce,source,peer,1000,40000,0,3,k),"bind fresh request")
 check(ice_tcp_close(k,3),"close while a reliable check is pending")
 count=count_keys(k)
 check(!ice_deliver(s,p,q,t,udp_nonce,peer,source,reply,40001,"",3,k)&&count_keys(k)==count,"closed socket cannot validate or allocate ownership state")
 for(i=1;i<=4;i++){
  bad=(i==1?"01":i==2?"bad":i==3?"1.5":"9007199254740992")
  check(!ice_tcp_open(k,bad,"active",logical,peer),"malformed or inexact serial is rejected")
 }
 check(ice_tcp_open(k,"9007199254740990","active",logical,peer),"large serial reserves exactly")
 check(ice_tcp_open(k,"9007199254740991","active",logical,peer),"adjacent large serial does not alias")
 check(ice_tcp_ready(k,"9007199254740991",source)&&ice_tcp_ready(k,"9007199254740990",source),"completions may arrive out of reservation order")
 check(ice_tcp_close(k,"9007199254740990")&&k["9007199254740991","source"]==source,"closing one large serial leaves its neighbor intact")

}
