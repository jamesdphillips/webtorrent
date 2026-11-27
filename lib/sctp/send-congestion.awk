function sctp_send_idle(s,now,    periods){
	if(!s["sent-any"]||s["flight"]||s["marked"]||s["cwnd"]<=4*s["pmdcs"])return
	periods=int((now-s["last-send"])/s["rto"])-s["idle-periods"]
	if(periods<=0)return
	if(!s["idle-periods"])s["ssthresh"]=s["cwnd"]
	s["idle-periods"]+=periods;if(periods>32)periods=32
	s["cwnd"]/=2^periods;if(s["cwnd"]<4*s["pmdcs"])s["cwnd"]=4*s["pmdcs"]
}
function sctp_send_grow(s,bytes,flight,    add,old){
	if(!bytes||s["recovery"])return
	if(s["cwnd"]<=s["ssthresh"]){
		if(flight<s["cwnd"])return
		add=(bytes<s["pmdcs"]?bytes:s["pmdcs"]);s["cwnd"]+=add
	}else{
		s["partial"]+=bytes
		if(flight<s["cwnd"]&&s["partial"]>s["cwnd"])s["partial"]=s["cwnd"]
		if(flight>=s["cwnd"]&&s["partial"]>=s["cwnd"]){old=s["cwnd"];s["cwnd"]+=s["pmdcs"];s["partial"]-=old}
	}
}
function sctp_send_reduce(s,timeout){
	s["ssthresh"]=s["cwnd"]/2;if(s["ssthresh"]<4*s["pmdcs"])s["ssthresh"]=4*s["pmdcs"]
	s["cwnd"]=(timeout?s["pmdcs"]:s["ssthresh"]);s["partial"]=0
}
