BEGIN{
 scenario="ICE TCP reconnect requires fresh validation and nomination"
 for(mode=1;mode<=3;mode++)for(r=1;r<=2;r++){
  tcp=(mode==1?"active":mode==2?"passive":"so");role=(r==1?"controlling":"controlled")
  loss_setup(tcp,role)
  old=ice_tx_new(s,p,t,selected_check,100,500);nonce="000000000000000000000010"
  check(ice_bind(s,p,t,old,nonce,source,peer,2000,100,0,1,k),"old in-flight check")
  t[old,"canceled"]=1
  check(ice_consent_send(cs,ct,4051,"000000000000000000000020",4000,k),"old pending consent")
  check(ice_tcp_lost(s,p,q,t,k,1,4052,cs,ct)&&s["selected",1,1]=="","loss withdraws the selected path")
  check(ice_tcp_open(k,2,tcp,logical,peer)&&ice_tcp_ready(k,2,source),"same tuple reconnect has a new owner serial")
  check(!ice_consent_begin(cs,ct,source,peer,51,4053,4000,s["generation"],2,k),"new socket cannot inherit old validation or consent")
  if(tcp=="passive"){
   check(ice_next(s,p,q,t,4100)==""&&s["state"]=="Running","passive waits without dialing or failing the checklist")
   id=ice_learn_check(s,p,1,1,logical,peer,2000,tcp)
   check(id==selected_check&&ice_trigger(s,p,q,t,id,0),"authenticated incoming reconnect queues validation")
  }
  token=ice_next(s,p,q,t,4150)
  check(token!=""&&t[token,"pair"]==selected_check,"fresh connection check scheduled")
  check(ice_bind(s,p,t,token,nonce,source,peer,2000,4150,0,2,k),"fresh check binds new socket even with a colliding old wire ID")
  check(!ice_deliver(s,p,q,t,nonce,peer,source,reply,4151,"",1,k)&&t["live"]==1,"late old-socket reply cannot satisfy the fresh check")
  check(ice_deliver(s,p,q,t,nonce,peer,source,reply,4152,"",2,k)==1,"fresh socket validates")
  fresh=p[selected_check,"valid"]
  check(fresh!=selected_valid&&p[selected_valid,"invalid"]&&p[fresh,"connection"]==2&&!p[fresh,"nominated"],"new validation does not inherit old nomination")
  check(s["selected",1,1]=="","media path remains unselected before nomination")
  if(role=="controlling"){
   check(ice_nominate(s,p,q,t,fresh),"regular re-nomination")
   token=ice_next(s,p,q,t,4200);nonce="000000000000000000000011"
   check(ice_bind(s,p,t,token,nonce,source,peer,2000,4200,0,2,k),"nomination uses new socket")
   check(ice_deliver(s,p,q,t,nonce,peer,source,reply,4201,"",2,k)==1,"nomination validated")
  }else check(ice_trigger(s,p,q,t,selected_check,1),"authenticated peer nomination selects fresh validation")
  check(s["selected",1,1]==fresh&&s["state"]=="Completed","only the fresh path becomes selected")
  confirmed=k[2,"confirmed"]
  check(ice_consent_begin(cs,ct,source,peer,confirmed,4202,4000,s["generation"],2,k),"new consent starts from fresh same-socket ICE confirmation")
  check(cs["connection"]==2&&cs["state"]=="active"&&!("n" in ct),"old consent transaction state is gone")
 }
}
