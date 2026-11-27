function check(ok,label){checks++;if(!ok){print "FAIL: reactor receive "label>"/dev/stderr";exit 1}}
# Association establishment and transport are controlled; receive/reset code is real.
function shutdown_alive(s,now){}
function channel_shutdown_handle(p,n,at){return 0}
function channel_shutdown_repeat(type){}
function channel_emit(p,n,    d,k){
	check(sctp_valid(p,n,202),"emitted packet checksum/tag")
	emitted++;out_type[emitted]=p[13];out_hex[emitted]=bytes_hex(p,1,n)
	if(p[13]==64){
		check(sctp_idata_fields(p,n,13,d)>0,"emitted I-DATA header")
		out_mid=d["mid"];out_u=d["unordered"];out_ppid=d["ppid"]
	}
	if(p[13]==130){check(sr_parse(p,n,13,d)==1,"emitted RE-CONFIG wire");reset_packets++}
}
function init(mode){
	peer_max=65536;association["state"]="ESTABLISHED";association["source"]=5000;association["dest"]=5001
	association["tag"]=local_tag=101;association["peer-tag"]=202;association["peer-tsn"]=100
	association["outbound"]=association["inbound"]=64;association["window"]=131072
	association["pr"]=association["reset"]=1;association["idata"]=mode
	first_tsn=10;now=0;dtls_client=1;stage="open";aq["head"]=aq["send-head"]=1
	check(channel_peer_init()&&rx_ready&&rx["idata"]==mode,"production receive-mode initialization")
	if(mode)check(rx["i-reserve"]==256,"production policy reserves all current and held MID prefixes")
}
function deliver(p,n){
	check(n&&sctp_valid(p,n,101),"peer packet wire");now++
	check(channel_receive(p,n)==1,"production packet receive");app_pump()
}
function user(tsn,sid,mid,flags,value,b,n,    p,size){
	size=sctp_idata(p,5001,5000,101,tsn,sid,mid,flags,value,b,n);deliver(p,size)
}
function acknowledge(    p,n){
	n=sctp_sack(p,5001,5000,101,u32_delta(tx["next"],1),131072);deliver(p,n)
}
function open_body(b,weight,    i){
	for(i=1;i<=12;i++)b[i]=0
	b[1]=3;b[2]=128;be_put(b,3,weight,2)
}
function notice(serial,type,sid,size,    path,line,parts){
	path=app_directory "/" (serial-1)%64 ".meta"
	check((getline line<path)>0,"notice metadata exists");close(path);split(line,parts," ")
	check(parts[1]==serial&&parts[2]==type&&parts[3]==sid&&parts[5]==size,"notice metadata fields")
}
function consume(serial){check(app_consume(serial),"production inbox consumption")}
function reset_request(seq,last,sid,    d,p,n){
	d["count"]=1;d[1,"type"]=13;d[1,"seq"]=seq;d[1,"response"]=9;d[1,"last"]=last
	d[1,"count"]=1;d[1,1]=sid
	n=sr_encode(p,5001,5000,101,d);deliver(p,n)
}
function reset_response(seq,    d,p,n){
	d["count"]=1;d[1,"type"]=16;d[1,"seq"]=seq;d[1,"result"]=1
	n=sr_encode(p,5001,5000,101,d);deliver(p,n)
}
