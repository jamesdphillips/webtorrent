BEGIN{
 scenario="ICE TCP transport identity prototype"
 local=ice_endpoint(4,"7f000001",9,0);remote=ice_endpoint(4,"7f000001",6881,0)
 check(ice_reset(s,p,q,t,"controlling","8000000000000000",0,50),"reset")
 a=ice_candidate(c,"local",1,1,local,local,1000,"udpL","host")
 b=ice_candidate(c,"local",1,1,local,local,900,"tcpL","host","active")
 check(a&&b&&a!=b&&c["local","n"]==2,"same endpoint UDP/TCP local candidates coexist")
 a=ice_candidate(c,"remote",1,1,remote,remote,1000,"udpR","host")
 b=ice_candidate(c,"remote",1,1,remote,remote,900,"tcpR","host","passive")
 check(a&&b&&a!=b&&c["remote","n"]==2,"same endpoint UDP/TCP remote candidates coexist")
 check(ice_form(s,p,q,c,100)&&p["n"]==2,"only two compatible pairs share one checklist")
 check(s["groups"]==1&&s["components",1]==1,"protocols share the selection group")
 a=p["key",1 SUBSEP 1 SUBSEP local SUBSEP remote]
 b=p["key",ice_net_key(1 SUBSEP 1 SUBSEP local SUBSEP remote,"active")]
 check(a&&b&&a!=b&&p[a,"tcp"]==""&&p[b,"tcp"]=="active","pair keys keep transport distinct")
 check(s["local-count"]==2&&s["remote-count"]==2,"admission preserves transport metadata")
 check(ice_local_match(s,local,1,1)==1&&ice_local_match(s,local,1,1,"active")==2,"lookup cannot prefer a higher priority from another transport")
 for(i=1;i<=4;i++){
  lt=(i==1?"":i==2?"active":i==3?"passive":"so")
  for(j=1;j<=4;j++){
   rt=(j==1?"":j==2?"active":j==3?"passive":"so")
   expected=(i==1&&j==1)||(i==2&&j==3)||(i==3&&j==2)||(i==4&&j==4)
   check(ice_tcp_pair(lt,rt)==expected,"complete 4x4 role compatibility table")
  }
 }
 array_clear(c);ice_reset(s,p,q,t,"controlling","8000000000000000",0,50)
 for(i=1;i<=4;i++){
  tcp=(i==1?"":i==2?"active":i==3?"passive":"so")
  check(ice_candidate(c,"local",1,1,local,local,1000+i,"l"i,"host",tcp),"register local role")
  check(ice_candidate(c,"remote",1,1,local,local,1000+i,"r"i,"host",tcp),"register remote role")
 }
 check(ice_form(s,p,q,c,100)&&p["n"]==3,"outbound checklist prunes passive and excludes incompatible roles")
 for(i=1;i<=p["n"];i++)check(p[i,"tcp"]!="passive","passive never initiates a connection")
 array_clear(c);ice_reset(s,p,q,t,"controlled","8000000000000000",0,50)
 check(ice_candidate(c,"local",1,1,local,local,1000,"passive","host","passive"),"passive candidate")
 check(ice_await(s,p,q,c,100),"passive with no remote waits for authenticated inbound checks")
 peer=ice_endpoint(4,"7f000001",44444,0)
 udp=ice_remote(s,1,1,peer,2000,"udpPeer","host")
 learned=ice_learn_check(s,p,1,1,local,peer,1000,"passive")
 check(learned&&p[learned,"tcp"]=="passive","authenticated incoming TCP check creates triggered pair")
 check(s["remote-count"]==2&&s["remote",udp,"tcp"]==""&&s["remote",2,"tcp"]=="active","learned TCP peer cannot alias an existing UDP peer")
 check(ice_trigger(s,p,q,t,learned,0)&&ice_next(s,p,q,t,0)!="","passive can check over an accepted connection")
 n=c["local","n"]
 check(!ice_candidate(c,"local",1,1,peer,peer,1000,"bad","host","active")&&c["local","n"]==n,"signaled active port must be 9 without allocating state")
 check(!ice_candidate(c,"local",1,1,local,local,1000,"bad","host","bogus")&&c["local","n"]==n,"unknown TCP type cannot allocate state")
 ice_reset(s,p,q,t,"controlling","8000000000000000",0,50)
 a=ice_local(s,local,1000,local,1,1,"","host")
 b=ice_local(s,local,1000,local,1,1,"","host","active")
 check(a!=b&&s["local",a,"foundation"]!=s["local",b,"foundation"],"fallback foundations include transport")
 array_clear(c);ice_reset(s,p,q,t,"controlling","8000000000000000",0,50)
 ice_candidate(c,"local",1,1,local,local,1000,"passive","host","passive")
 check(ice_await(s,p,q,c,100),"controlling passive-only agent also accepts incoming checks")
 array_clear(c);ice_reset(s,p,q,t,"controlling","8000000000000000",0,50)
 ice_candidate(c,"local",1,1,local,local,1000,"udp","host")
 check(ice_await(s,p,q,c,100),"RFC 8445 7.3 permits controlling UDP peer-reflexive recovery")

}
