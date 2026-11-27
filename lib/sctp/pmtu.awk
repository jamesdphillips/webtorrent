# SCTP budgets; wire sizes include IP.
function sctp_pmtu_time(s,now){return ("ready" in s)&&s["ready"]&&uint(now,9007199254140991)&&now>=s["clock"]}
function sctp_pmtu_base(s,now){
	s["clock"]=now;s["state"]="BASE";s["mtu"]=s["min"];s["mtu-wire"]=0
	s["pending"]=s["wire"]=s["tries"]=0;s["target"]=s["base"];s["next"]=now
}
function sctp_pmtu_init(s,minimum,base,maximum,epoch,now){
	if(!uint(minimum,4096)||minimum<32||minimum%4||!uint(base,4096)||base<minimum||base%4||!uint(maximum,4096)||maximum<base||maximum%4||!uint(epoch,9007199254740991)||!uint(now,9007199254140991))return 0
	array_clear(s);s["ready"]=1;s["serial"]=0;s["min"]=minimum;s["base"]=base;s["max"]=maximum;s["epoch"]=epoch
	sctp_pmtu_base(s,now);return 1
}
function sctp_pmtu_path(s,minimum,base,maximum,epoch,now,    serial){
	if(!sctp_pmtu_time(s,now)||!uint(epoch,9007199254740991)||epoch<=s["epoch"])return 0
	serial=s["serial"];if(!sctp_pmtu_init(s,minimum,base,maximum,epoch,now))return 0
	s["serial"]=serial;return 1
}
function sctp_pmtu_restart(s,now){if(!sctp_pmtu_time(s,now))return 0;sctp_pmtu_base(s,now);return 1}
function sctp_pmtu_disable(s,now){if(!sctp_pmtu_time(s,now))return 0;sctp_pmtu_base(s,now);s["state"]="DISABLED";return 1}
function sctp_pmtu_grow(s,    n){n=s["mtu"]+4*int((s["mtu"]+15)/16);return n<s["max"]?n:s["max"]}
function sctp_pmtu_complete(s,now){s["state"]="SEARCH_COMPLETE";s["next"]=now+600000}
function sctp_pmtu_tick(s,now){
	if(!sctp_pmtu_time(s,now))return -1
	s["clock"]=now
	if(s["pending"]){
		if(now<s["due"])return 0
		s["pending"]=s["wire"]=0
		if(++s["tries"]==3){
			if(s["state"]=="SEARCHING")sctp_pmtu_complete(s,now)
			else{
				s["state"]=(s["state"]=="ERROR"&&s["target"]==s["min"]?"DISABLED":"ERROR")
				s["target"]=s["mtu"]=s["min"];s["mtu-wire"]=s["tries"]=0
			}
		}
	}
	if(s["state"]=="DISABLED")return 0
	if(s["state"]=="SEARCH_COMPLETE"){
		if(now<s["next"])return 0
		if(s["mtu"]==s["max"]){s["next"]=now+600000;return 0}
		s["state"]="SEARCHING";s["target"]=sctp_pmtu_grow(s);s["tries"]=0
	}
	return s["target"]
}
function sctp_pmtu_probe(s,size,now,delay){
	if(!length(delay))delay=16000
	if(!sctp_pmtu_time(s,now)||s["pending"]||s["state"]!~/^(BASE|SEARCHING|ERROR)$/||!uint(delay,60000)||delay<16000||!uint(size,s["max"])||size%4||(s["state"]=="SEARCHING"?size<=s["mtu"]:size!=s["target"])||!uint(s["serial"]+0,9007199254740990))return 0
	s["clock"]=now;s["target"]=size;s["pending"]=++s["serial"];s["due"]=now+delay;s["wire"]=0;return s["pending"]
}
function sctp_pmtu_wire(s,epoch,token,bytes,df,now){
	if(!sctp_pmtu_time(s,now)||!uint(epoch,9007199254740991)||epoch!=s["epoch"]||!s["pending"]||token!=s["pending"]||now>=s["due"]||!uint(df,1)||!uint(bytes,65575)||bytes<s["target"])return 0
	if(!df||(s["wire"]&&bytes!=s["wire"])){sctp_pmtu_disable(s,now);return 0}
	s["clock"]=now;s["wire"]=bytes;return 1
}
function sctp_pmtu_ack(s,epoch,token,now){
	if(!sctp_pmtu_time(s,now)||!uint(epoch,9007199254740991)||epoch!=s["epoch"]||!s["pending"]||token!=s["pending"]||!s["wire"]||now>=s["due"])return 0
	s["clock"]=now;s["mtu"]=s["target"];s["mtu-wire"]=s["wire"];s["pending"]=s["wire"]=s["tries"]=0
	if(s["mtu"]==s["max"])sctp_pmtu_complete(s,now)
	else if(s["mtu"]<s["base"]){s["state"]="ERROR";s["target"]=s["base"]}
	else{s["state"]="SEARCHING";s["target"]=sctp_pmtu_grow(s)}
	return 1
}
