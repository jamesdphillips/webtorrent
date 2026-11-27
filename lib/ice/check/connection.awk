# Connection ownership outlives a checklist generation; serials never reuse a closed socket.
function ice_tcp_id(serial){return serial~/^[1-9][0-9]*$/&&length(serial)<=16&&serial+0<=9007199254740991&&serial+0==int(serial)?sprintf("%.0f",serial):""}
function ice_tcp_open(k,serial,tcp,base,peer,    a,b) {
	if(!ice_tcp_type(tcp)||tcp==""||!ice_endpoint_valid(base)||!ice_endpoint_valid(peer)||ice_tcp_id(serial)==""||serial+0<=k["last"]+0||k["live"]>=256)return 0
	split(base,a,":");split(peer,b,":");if(a[1]!=b[1])return 0
	serial=ice_tcp_id(serial)
	k["last"]=serial;k["live"]++;k[serial,"tcp"]=tcp;k[serial,"base"]=base;k[serial,"peer"]=peer
	return 1
}
function ice_tcp_ready(k,serial,source,    a,b) {
	serial=ice_tcp_id(serial)
	if(!((serial SUBSEP "tcp") in k)||k[serial,"source"]!=""||!ice_endpoint_valid(source))return 0
	split(source,a,":");split(k[serial,"base"],b,":")
	if(a[1]!=b[1]||"x"a[2]!="x"b[2]||a[4]!=b[4]||(k[serial,"tcp"]!="active"&&a[3]!=b[3]))return 0
	k[serial,"source"]=source;return 1
}
function ice_tcp_close(k,serial,    key,prefix) {
	serial=ice_tcp_id(serial)
	if(!((serial SUBSEP "tcp") in k))return 0
	prefix=serial SUBSEP
	for(key in k)if(index(key,prefix)==1)delete k[key]
	k["live"]--;return 1
}
function ice_tcp_bound(k,serial,tcp,base,source,peer) {
	serial=ice_tcp_id(serial)
	return (serial SUBSEP "tcp") in k&&k[serial,"source"]!=""&&"x"source=="x"k[serial,"source"]&&"x"peer=="x"k[serial,"peer"]&&(("x"tcp=="x"k[serial,"tcp"]&&"x"base=="x"k[serial,"base"])||(tcp=="so"&&"x"base=="x"source))
}
function ice_tcp_timeout(s,timeout) {
	if(timeout<1||timeout>9007199254740991||timeout!=int(timeout))return 0
	s["tcp-timeout"]=timeout;return 1
}
function ice_tcp_socket(k,serial,base,peer) {
	serial=ice_tcp_id(serial)
	return (serial SUBSEP "tcp") in k&&k[serial,"source"]!=""&&"x"base=="x"k[serial,"source"]&&"x"peer=="x"k[serial,"peer"]
}
