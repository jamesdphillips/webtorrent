BEGIN{
 scenario="ICE TCP owned connection resource bounds"
 base=ice_endpoint(4,"7f000001",9,0);peer=ice_endpoint(4,"7f000001",4001,0)
 for(i=1;i<=256;i++)check(ice_tcp_open(k,i,"active",base,peer),"bounded ownership reservation")
 check(k["live"]==256&&!ice_tcp_open(k,257,"active",base,peer)&&k["last"]==256,"exhaustion rejects before consuming a serial")
 check(ice_tcp_close(k,128)&&k["live"]==255,"release one slot")
 check(!ice_tcp_open(k,128,"active",base,peer),"released serial cannot be reused")
 check(ice_tcp_open(k,257,"active",base,peer)&&k["live"]==256,"a fresh serial uses the freed slot")
 for(i=1;i<=257;i++)ice_tcp_close(k,i)
 check(k["live"]==0&&k["last"]==257&&count_keys(k)==2,"closed records leave only bounded live count and high-water mark")
 large=9007199254740991;source=ice_endpoint(4,"7f000001",4000,0)
 check(ice_tcp_open(k,large,"active",base,peer)&&ice_tcp_ready(k,large,source),"largest exact numeric serial owns a socket")
 ice_reset(s,p,q,t,"controlling","8000000000000000",0,50)
 ice_local(s,base,2000,base,1,1,"active","host","active")
 id=ice_pair(s,p,1,1,base,peer,"pair",2000,2000,"active");ice_prepare(s,p,q,100)
 token=ice_next(s,p,q,t,0);nonce="000000000000000000000001"
 check(ice_bind(s,p,t,token,nonce,source,peer,2000,0,0,large,k),"large serial binds a real transaction")
 reply["code"]=0;reply["family"]=4;reply["address"]="7f000001";reply["port"]=4000
 check(ice_deliver(s,p,q,t,nonce,peer,source,reply,1,"",large,k)==1,"large serial receives its authenticated response")
 check(k["9007199254740991","generation"]==1&&k["9007199254740991","confirmed"]==1,"confirmation evidence uses the exact serial key")
 check(ice_consent_begin(cs,ct,source,peer,1,1,4000,1,large,k),"large serial starts socket-bound consent")
 check(ice_consent_send(cs,ct,4001,nonce,4000,k)&&ice_consent_reply(cs,ct,4002,nonce,peer,source,0,large,k)==1,"large serial sends and grants consent")
 check(ice_tcp_lost(s,p,q,t,k,large,4003,cs,ct)&&cs["state"]=="closed"&&k["live"]==0,"large serial closure retires all its state")

}
