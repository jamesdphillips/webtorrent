function utp_init(s,id,seq,window,    key){
	if(!utp_uint(id,65535) || !utp_uint(seq,65535) || !utp_uint(window,4294967295))return 0
	for(key in s)delete s[key]
	s["phase"]="syn-sent";s["recv"]=id;s["send"]=(id+1)%65536
	s["syn"]=seq;s["next"]=(seq+1)%65536;s["ack"]=0
	s["space"]=window;s["reply"]=0
	return 1
}
function utp_accept(s,h,seq,window,now){
	if(h["type"]!=4 || !utp_uint(now,9007199254740991) || !utp_init(s,h["id"],seq,window))return 0
	s["phase"]="syn-recv";s["recv"]=(h["id"]+1)%65536;s["send"]=h["id"]
	s["syn"]=h["seq"];s["synack"]=seq;s["next"]=seq;s["ack"]=h["seq"]
	s["peer_window"]=h["window"];s["reply"]=(now%4294967296-h["time"]+4294967296)%4294967296
	return 1
}
# 0: ignore, 1: accepted, 2: repeat SYN/STATE exchange, -1: reset.
function utp_control(s,h,now,    delta){
	if(!utp_uint(now,9007199254740991) || s["phase"]=="reset" || s["phase"]=="")return 0
	if(h["type"]==3){
		if(h["id"]!=s["recv"] && h["id"]!=s["send"])return 0
		s["phase"]="reset";return -1
	}
	if(h["type"]==4){
		if(s["phase"]!="syn-recv" || h["id"]!=s["send"] || h["seq"]!=s["syn"])return 0
		s["reply"]=(now%4294967296-h["time"]+4294967296)%4294967296
		return 2
	}
	if(h["id"]!=s["recv"])return 0
	delta=utp_delta(h["ack"],(s["next"]+65535)%65536)
	if(delta && delta<32768)return 0
	if(s["phase"]=="syn-sent"){
		if(h["type"]!=2 || h["ack"]!=s["syn"])return 0
		s["ack"]=(h["seq"]+65535)%65536;s["phase"]="connected"
	}else if(s["phase"]=="syn-recv" && h["type"]==0)s["phase"]="connected"
	s["peer_window"]=h["window"];s["reply"]=(now%4294967296-h["time"]+4294967296)%4294967296
	return 1
}
function utp_header(s,h,type,now,    key){
	if(!utp_uint(type,4) || !utp_uint(now,9007199254740991) || s["phase"]=="reset" || s["phase"]=="")return 0
	if(s["phase"]=="syn-sent" && type!=4 && type!=3)return 0
	if(type==4 && s["phase"]!="syn-sent")return 0
	for(key in h)delete h[key]
	h["type"]=type;h["id"]=(type==4?s["recv"]:s["send"])
	h["seq"]=(type==4?s["syn"]:(type==2 && s["phase"]=="syn-recv"?s["synack"]:s["next"]))
	h["ack"]=s["ack"];h["time"]=now%4294967296;h["delay"]=s["reply"];h["window"]=s["space"]
	return 1
}
function utp_sent(s,type){if(type==0 || type==1)s["next"]=(s["next"]+1)%65536}
# Call only after retaining or delivering the next complete packet's payload.
function utp_received(s,seq){
	if(!utp_uint(seq,65535) || seq!=(s["ack"]+1)%65536)return 0
	s["ack"]=seq;return 1
}
