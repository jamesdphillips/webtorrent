function ice_tie_valid(tie) {return length(tie)==16 && tie~/^[0-9A-Fa-f]+$/}
function ice_ta(local_ta,remote_ta) {
	if(local_ta==0)local_ta=50
	if(remote_ta==0)remote_ta=50
	if(local_ta<5||remote_ta<5||local_ta!=int(local_ta)||remote_ta!=int(remote_ta))return -1
	return local_ta>remote_ta?local_ta:remote_ta
}
function ice_reset(s,p,q,t,role,tie,now,ta,    key,generation) {
	if((role!="controlling"&&role!="controlled")||!ice_tie_valid(tie)||now<0||now>9007199254740991||now!=int(now)||ta<5||ta>9007199254740991||ta!=int(ta))return 0
	generation=s["generation"]+1
	for(key in s)delete s[key]
	for(key in p)delete p[key]
	for(key in q)delete q[key]
	for(key in t)delete t[key]
	s["generation"]=generation;s["role"]=role;s["tie"]=tolower(tie)
	s["clock"]=now;s["due"]=now;s["ta"]=ta
	return 1
}
function ice_credentials_valid(ufrag,password) {
	return length(ufrag)>=4&&length(ufrag)<=256&&ufrag~/^[A-Za-z0-9+\/]+$/&&length(password)>=22&&length(password)<=256&&password~/^[A-Za-z0-9+\/]+$/
}
# Random credentials are supplied by the caller; changing them requires restart.
function ice_credentials(s,ufrag,password) {
	if(!ice_credentials_valid(ufrag,password))return 0
	if(s["ufrag"]!=""&&("x"ufrag!="x"s["ufrag"]||"x"password!="x"s["password"]))return 0
	s["ufrag"]=ufrag;s["password"]=password
	return 1
}
function ice_restart(s,p,q,t,ufrag,password,now,ta,tie) {
	if(!ice_credentials_valid(ufrag,password)||"x"ufrag=="x"s["ufrag"]||"x"password=="x"s["password"]||now<s["clock"])return 0
	if(tie=="")tie=s["tie"]
	if(!ice_reset(s,p,q,t,s["role"],tie,now,ta))return 0
	return ice_credentials(s,ufrag,password)
}
# Call only after message integrity and credential/generation checks.
# -1 malformed, 0 same role, 1 switched, 487 authenticated role conflict.
function ice_change_role(s,p,role,    id,key) {
	if(s["role"]==role)return
	s["role"]=role
	for(id=1;id<=p["n"];id++){p[id,"nominate"]="";p[id,"remote-nominate"]=""}
	for(key in s)if(index(key,"nominating" SUBSEP)==1)delete s[key]
	ice_reprioritize(s,p)
}
function ice_role_request(s,p,remote_role,remote_tie,    compare) {
	if(s["role"]!="controlling"&&s["role"]!="controlled")return -1
	if(!ice_tie_valid(remote_tie)||(remote_role!="controlling"&&remote_role!="controlled"))return -1
	if(s["role"]!=remote_role)return 0
	compare=("x"s["tie"] >= "x"tolower(remote_tie))
	if((s["role"]=="controlling"&&compare)||(s["role"]=="controlled"&&!compare))return 487
	ice_change_role(s,p,s["role"]=="controlling"?"controlled":"controlling")
	return 1
}
