# Run only on an authenticated packet. Returned fields do not mutate ICE state.
function ice_unknown(a,out,    key,n) {
	for(key in a)if(key<32768&&!index("|1|6|8|9|10|20|21|28|29|30|32|36|37|","|" key "|"))out["unknown",++n]=key+0
	out["unknown-count"]=n+0
	return n+0
}
function ice_request_name(b,n,a,out,local_ufrag,    at,i,name,parts) {
	array_clear(out)
	if(!stun_layout(b,n,a)||be_get(b,1,2)!=1)return 400
	at=a[6];if(!at)return 400
	if(be_get(b,at+2,2)>513)return 401
	for(i=at+4;i<at+4+be_get(b,at+2,2);i++)name=name sprintf("%c",b[i])
	if(split(name,parts,":")!=2||name!~/^[A-Za-z0-9+\/]+:[A-Za-z0-9+\/]+$/||length(parts[1])<4||length(parts[1])>256||length(parts[2])<4||length(parts[2])>256)return 401
	if("x"parts[1]!="x"local_ufrag)return 401
	out["remote-ufrag"]=parts[2];out["transaction"]=bytes_hex(b,9,12)
	return 0
}
function ice_consent_fields(b,n,a,out,local_ufrag,    code){
 if(a[36]||a[37]||a[32809]||a[32810])return -1
 code=ice_request_name(b,n,a,out,local_ufrag)
 return code?code:(ice_unknown(a,out)?420:0)
}
function ice_request_fields(b,n,a,out,local_ufrag,remote_ufrag,    role,code) {
 code=ice_request_name(b,n,a,out,local_ufrag);if(code)return code
	if(!a[36]||be_get(b,a[36]+2,2)!=4)return 400
	out["priority"]=be_get(b,a[36]+4,4)
	if(out["priority"]<1||out["priority"]>2147483647)return 400
	if((32809 in a)+(32810 in a)!=1)return 400
	role=(32810 in a?32810:32809)
	if(be_get(b,a[role]+2,2)!=8||((37 in a)&&(be_get(b,a[37]+2,2)!=0||role!=32810)))return 400
	if(ice_unknown(a,out))return 420
	out["role"]=(role==32810?"controlling":"controlled");out["tie"]=bytes_hex(b,a[role]+4,8)
	out["nominate"]=(37 in a)
	return 0
}
function ice_response_fields(b,n,a,out,transaction,    kind,at,i,port,address) {
	array_clear(out)
	if(!stun_layout(b,n,a)||"x"bytes_hex(b,9,12)!="x"tolower(transaction))return 0
	if((6 in a)||ice_unknown(a,out))return 0
	kind=be_get(b,1,2)
	if(kind==257){
		port=stun_mapped(b,a,address);if(port<1)return 0
		out["family"]=(address[0]==1?4:6);out["port"]=port
		for(i=1;i<=(address[0]==1?4:16);i++)out["address"]=out["address"] sprintf("%02x",address[i])
		out["code"]=0
	}else if(kind==273){
		at=a[9];if(!at||be_get(b,at+2,2)<4||b[at+4]||b[at+5]||b[at+6]<3||b[at+6]>6||b[at+7]>99)return 0
		out["code"]=b[at+6]*100+b[at+7]
		if(out["code"]==420&&(!a[10]||be_get(b,a[10]+2,2)<2||be_get(b,a[10]+2,2)%2))return 0
	}else return 0
	return 1
}
