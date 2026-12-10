# Staged credentials serve checks without changing a still-live generation.
$1=="stage-init"{answer(NF==3&&agent_stage_open($2,$3)?"STAGED":"INVALID");next}
$1=="stage-own"{answer(NF==5&&agent_stage_own($2,$3,$4,($5=="-"?"":$5))?"STAGED":"INVALID");next}
$1=="stage-peer"{answer(NF==3&&agent_stage_peer($2,$3)?"STAGED":"INVALID");next}
$1=="stage-adopt"{answer(NF==1&&agent_stage_adopt()?"STAGED":"INVALID");next}
$1=="stage-drop"{agent_stage_drop();answer("STAGED");next}
$1=="stage-request"{agent_staged($2,$3,$4,$5,"","");next}
function agent_stage_open(ufrag,password){
 if(stage["generation"]||!ice_credentials_valid(ufrag,password)||!ice_reset(stage,stage_pairs,stage_q,stage_t,s["role"],s["tie"],s["clock"],50))return 0
 if(!ice_credentials(stage,ufrag,password))return 0
 agent_early_role();return 1
}
function agent_stage_own(list,component,base,tcp,    key){
 key=ice_net_key(base,tcp)
 if(!stage["generation"]||list!=1||component!=1||!ice_endpoint_valid(base)||!ice_tcp_type(tcp)||(!(key in stage_owned)&&stage_owned["n"]>=256))return 0
 if(!(key in stage_owned))stage_owned["n"]++
 stage_owned[key]=1;stage_owned[key,"list"]=list;stage_owned[key,"component"]=component
 return 1
}
function agent_stage_peer(ufrag,lite){
 if(!stage["generation"]||!ice_credentials_valid(ufrag,stage["password"])||lite!~/^[01]$/||(stage["remote"]!=""&&"x"stage["remote"]!="x"ufrag))return 0
 stage["remote"]=ufrag;if(lite==1)ice_change_role(stage,stage_pairs,"controlling")
 agent_early_role();return 1
}
function agent_stage_adopt(){
 if(!stage["generation"]||s["prepared"]||"x"s["ufrag"]!="x"stage["ufrag"]||"x"s["password"]!="x"stage["password"]||(stage["remote"]!=""&&"x"remote_ufrag!="x"stage["remote"]))return 0
 if(stage["clock"]>s["clock"])s["clock"]=stage["clock"]
 ice_change_role(s,p,stage["role"]);adopting=1;return 1
}
function agent_staged(now,source,base,hex,tcp,connection){
 if(!stage["generation"]){answer("IGNORE");return}
 agent_request(now,source,base,hex,tcp,connection,stage,stage_pairs,stage_owned,1,stage["remote"])
}
function agent_stage_drop(){
 array_clear(stage);array_clear(stage_owned);array_clear(pending);array_clear(nominees)
 array_clear(stage_pairs);array_clear(stage_q);array_clear(stage_t);adopting=0
}
