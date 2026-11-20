function ice_test_start(role,components,    i,id) {
	ice_reset(s,p,q,t,role,"8000000000000000",0,50)
	ice_credentials(s,"oldU","0000000000000000000001")
	for(i=1;i<=components;i++){
		locals[i]=ice_endpoint(4,"7f000001",11110+i,0)
		remotes[i]=ice_endpoint(4,"7f000001",22220+i,0)
		ice_local(s,locals[i],1001-i,locals[i])
		id=ice_pair(s,p,1,i,locals[i],remotes[i],"f"i,1001-i,901-i)
	}
	ice_prepare(s,p,q,100)
	return 1
}
function ice_test_send(now,    token,id) {
	token=ice_next(s,p,q,t,now);check(token!="","scheduled check")
	id=t[token,"pair"];wire_nonce=sprintf("%024x",++wire_serial)
	check(ice_bind(s,p,t,token,wire_nonce,p[id,"base"],p[id,"remote"],1845494271,now),"bound check")
	return token
}
function ice_test_reply(port,    key) {
	for(key in reply)delete reply[key]
	reply["code"]=0;reply["family"]=4;reply["address"]="7f000001";reply["port"]=port
}
function count_keys(array,    key,n) {for(key in array)n++;return n+0}
