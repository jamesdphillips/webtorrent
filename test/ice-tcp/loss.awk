BEGIN{
 scenario="ICE TCP loss isolates sockets and transports"
 for(mode=1;mode<=3;mode++)for(r=1;r<=2;r++){
  tcp=(mode==1?"active":mode==2?"passive":"so");role=(r==1?"controlling":"controlled")
  loss_setup(tcp,role)
  udp=ice_pair(s,p,2,1,source,peer,"udp",1000,1000)
  ice_local(s,source,1000,source,2,1,"udp","host")
  other_peer=ice_endpoint(4,"7f000001",4500,0);active=ice_endpoint(4,"7f000001",9,0)
  other=ice_pair(s,p,3,1,active,other_peer,"other",1000,1000,"active")
  check(ice_tcp_open(k,2,"active",active,other_peer)&&ice_tcp_ready(k,2,source),"unrelated socket ready")
  old=ice_tx_new(s,p,t,selected_check,100,500);old_nonce="000000000000000000000010"
  check(ice_bind(s,p,t,old,old_nonce,source,peer,1000,100,0,1,k),"retained check on selected socket")
  t[old,"canceled"]=1
  ut=ice_tx_new(s,p,t,udp,100,500)
  check(ice_bind(s,p,t,ut,"000000000000000000000011",source,peer,1000,100,0),"unrelated UDP transaction")
  ot=ice_tx_new(s,p,t,other,100,500)
  check(ice_bind(s,p,t,ot,"000000000000000000000012",source,other_peer,1000,100,0,2,k),"unrelated TCP transaction")
  ice_enqueue(p,q,selected_check);ice_enqueue(p,q,udp);ice_enqueue(p,q,other)
  check(ice_consent_send(cs,ct,4051,"000000000000000000000013",4000,k),"pending consent reply")
  check(!ice_tcp_lost(s,p,q,t,k,1,99,cs,ct)&&k["live"]==2,"stale owner clock cannot mutate state")
  check(ice_tcp_lost(s,p,q,t,k,1,4052,cs,ct),"owner reports closure")
  check(k["live"]==1&&k[2,"source"]==source,"other socket survives")
  check(t["live"]==2&&!((old SUBSEP "generation") in t)&&(ut SUBSEP "generation") in t&&(ot SUBSEP "generation") in t,"only the lost socket transactions retire")
  check(p[selected_valid,"invalid"]&&!p[selected_valid,"nominated"]&&s["selected",1,1]=="","old selected validation and nomination disappear")
  check(cs["state"]=="closed"&&!("n" in ct),"pending consent dies immediately")
  check(q["queued",udp]&&q["queued",other],"unrelated triggered queues survive")
  check(p[selected_check,"connection"]==""&&p[selected_check,"current"]=="","check releases old socket and transaction identities")
  if(tcp=="passive")check(p[selected_check,"state"]=="Frozen"&&!q["queued",selected_check],"passive awaits an incoming reconnect")
  else check(p[selected_check,"state"]=="Waiting"&&q["queued",selected_check],"active or SO schedules a fresh check")
  check(!ice_deliver(s,p,q,t,old_nonce,peer,source,reply,4053,"",1,k),"late old response cannot restore validation")
  check(!ice_tcp_lost(s,p,q,t,k,1,4053,cs,ct)&&k["live"]==1,"duplicate close is harmless")
 }
 loss_setup("active","controlling")
 selected=selected_valid;other_peer=ice_endpoint(4,"7f000001",4500,0)
 other=ice_pair(s,p,1,1,logical,other_peer,"unused",1000,1000,"active")
 check(ice_tcp_open(k,2,"active",logical,other_peer)&&ice_tcp_ready(k,2,source),"unused socket")
 token=ice_tx_new(s,p,t,other,100,500)
 check(ice_bind(s,p,t,token,"000000000000000000000099",source,other_peer,1000,100,0,2,k),"retained unused transaction")
 t[token,"canceled"]=1;p[other,"state"]="Removed"
 check(ice_tcp_lost(s,p,q,t,k,2,101,cs,ct),"close unused connection after selection")
 check(s["selected",1,1]==selected&&!p[selected,"invalid"]&&s["state"]=="Completed","closing unused socket preserves selected media path")
 check(cs["state"]=="active"&&cs["connection"]==1&&k[1,"source"]==source,"selected socket retains its own consent")

}
