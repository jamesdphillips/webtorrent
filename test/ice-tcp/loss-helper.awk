function loss_setup(tcp,role,    local_priority,remote_type,token,nonce,valid) {
 array_clear(s);array_clear(p);array_clear(q);array_clear(t);array_clear(c);array_clear(k);array_clear(cs);array_clear(ct)
 source=ice_endpoint(4,"7f000001",4000,0);peer=ice_endpoint(4,"7f000001",4001,0)
 logical=(tcp=="active"?ice_endpoint(4,"7f000001",9,0):source)
 ice_reset(s,p,q,t,role,"8000000000000000",0,50)
 ice_candidate(c,"local",1,1,logical,logical,2000,"local","host",tcp)
 if(tcp=="passive"){
  check(ice_await(s,p,q,c,100),"passive waits")
  selected_check=ice_learn_check(s,p,1,1,logical,peer,2000,tcp)
 }else{
  ice_candidate(c,"remote",1,1,peer,peer,2000,"remote","host",ice_tcp_opposite(tcp))
  check(ice_form(s,p,q,c,100),"form check")
  selected_check=1
 }
 check(ice_tcp_open(k,1,tcp,logical,peer)&&ice_tcp_ready(k,1,source),"owned socket ready")
 if(tcp=="passive"||role=="controlled")check(ice_trigger(s,p,q,t,selected_check,role=="controlled"),"authenticated inbound check")
 token=ice_next(s,p,q,t,0);nonce="000000000000000000000001"
 check(token!=""&&ice_bind(s,p,t,token,nonce,source,peer,2000,0,0,1,k),"bind initial check")
 reply["code"]=0;reply["family"]=4;reply["address"]="7f000001";reply["port"]=4000
 check(ice_deliver(s,p,q,t,nonce,peer,source,reply,1,"",1,k)==1,"validate initial check")
 if(role=="controlling"){
  check(ice_nominate(s,p,q,t,p[selected_check,"valid"]),"regular nomination")
  token=ice_next(s,p,q,t,50);nonce="000000000000000000000002"
  check(ice_bind(s,p,t,token,nonce,source,peer,2000,50,0,1,k),"nomination binds same socket")
  check(ice_deliver(s,p,q,t,nonce,peer,source,reply,51,"",1,k)==1,"nomination validates")
 }
 selected_valid=s["selected",1,1]
 check(selected_valid!=""&&p[selected_valid,"connection"]==1,"path selected on socket one")
 check(ice_consent_begin(cs,ct,source,peer,k[1,"confirmed"],51,4000,s["generation"],1,k),"selected-path consent")
}
