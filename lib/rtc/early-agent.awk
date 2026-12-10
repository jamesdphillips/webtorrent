# Authenticated early checks get replies now, checklist work after remote credentials.
$1=="peer"{
 if(!local_only||NF!=3||!agent_stage_peer($2,$3)){answer("INVALID");next}
 remote_ufrag=$2;answer("PEER");next
}
function agent_defer(now,source,base,tcp,connection,    key,i,component,prior,connection_id){
 key=request["remote-ufrag"] SUBSEP base SUBSEP source SUBSEP tcp SUBSEP connection
 component=stage_owned[ice_net_key(base,tcp),"list"] SUBSEP stage_owned[ice_net_key(base,tcp),"component"]
 i=pending["key",key]
 if(!i&&pending["n"]>=64)return -1
 if(request["nominate"]&&nomination_policy=="single"){
  component=request["remote-ufrag"] SUBSEP component
  prior=pending["key",nominees[component]];connection_id=pending[prior,"connection"]
  if(prior&&nominees[component]!=key&&(connection_id==""||((connection_id SUBSEP "tcp") in k)))return 400
  nominees[component]=key
 }
 if(!i){i=++pending["n"];pending["key",key]=i}
 pending[i,"ufrag"]=request["remote-ufrag"];pending[i,"source"]=source;pending[i,"base"]=base
 pending[i,"tcp"]=tcp;pending[i,"connection"]=connection;pending[i,"priority"]=request["priority"]
 pending[i,"nominate"]=request["nominate"]||pending[i,"nominate"]
 stage["clock"]=now;return 0
}
function agent_resume(    i,connection,code){
 for(i=1;i<=pending["n"];i++){
  if("x"pending[i,"ufrag"]!="x"remote_ufrag)continue
  connection=pending[i,"connection"]
  if(connection!=""&&(!((connection SUBSEP "tcp") in k)||k[connection,"source"]==""))continue
  request["priority"]=pending[i,"priority"];request["nominate"]=pending[i,"nominate"]
  code=agent_admit(s["clock"],pending[i,"source"],pending[i,"base"],pending[i,"tcp"],connection)
  if(audit!=""){print "deferred",s["clock"],pending[i,"base"],pending[i,"source"],code>>audit;close(audit)}
 }
 local_only=0;agent_stage_drop()
}
function agent_early_role(    i){
 if(stage["early-role"]==stage["role"])return
 array_clear(nominees)
 for(i=1;i<=pending["n"];i++)pending[i,"nominate"]=0
 stage["early-role"]=stage["role"]
}
