function validation(serial,generation,at,    token,nonce) {
 if(!s["generation"]){ice_reset(s,p,q,t,"controlling","8000000000000000",at,50);ice_credentials(s,"u001","0000000000000000000001")}
 while(s["generation"]<generation){
  if(!ice_restart(s,p,q,t,sprintf("u%03d",s["generation"]+1),sprintf("%022d",s["generation"]+1),at,50,""))return 0
 }
 if(!p["n"]){ice_local(s,logical,2000,logical,1,1,"local","host","active");ice_pair(s,p,1,1,logical,peer,"pair",2000,2000,"active");ice_prepare(s,p,q,100)}
 token=ice_tx_new(s,p,t,1,at,500);nonce=sprintf("%024x",++validation_serial)
 if(!ice_bind(s,p,t,token,nonce,base,peer,2000,at,0,serial,k))return 0
 response["code"]=0;response["family"]=4;response["address"]="7f000001";response["port"]=4000
 return ice_deliver(s,p,q,t,nonce,peer,base,response,at,"",serial,k)==1
}
function own(serial,generation,at){return ice_tcp_open(k,serial,"active",logical,peer)&&ice_tcp_ready(k,serial,base)&&validation(serial,generation,at)}
