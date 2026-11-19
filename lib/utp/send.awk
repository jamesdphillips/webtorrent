function utp_tx_init(t,first,capacity,window,now,    key){
	if(!utp_uint(first,65535) || !utp_uint(capacity,65536) || !capacity || !utp_uint(window,4294967295) || !utp_uint(now,9007199254740991))return 0
	for(key in t)delete t[key]
	t["ack"]=(first+65535)%65536;t["next"]=first;t["capacity"]=capacity;t["window"]=window
	t["clock"]=now;t["rto"]=1000;t["used"]=t["count"]=t["flight"]=0
	return 1
}
# Caller retains immutable payloads while queued.
function utp_tx_queue(t,type,size,    seq){
	if(!t["capacity"] || t["failed"] || ("fin" in t) || !utp_uint(type,4) || type==2 || type==3)return -1
	if(!utp_uint(size,65515) || (type==0 && !size) || (type==4 && (size || t["count"])))return -1
	if(t["count"]>=1024 || size>t["capacity"]-t["used"])return -1
	seq=t["next"];t["next"]=(seq+1)%65536;t["len",seq]=size;t["type",seq]=type
	t["used"]+=size;t["count"]++
	if(type==1)t["fin"]=seq
	return seq
}
function utp_tx_receipt(t,seq,now,    rtt){
	if(t["got",seq])return
	t["got",seq]=1;t["flight"]-=t["len",seq];t["acked"]+=t["len",seq]
	rtt=(t["tries",seq]?50:now-t["sent",seq])
	if(t["ack_rtt"]<0 || rtt<t["ack_rtt"])t["ack_rtt"]=rtt
	if(!t["tries",seq] && now>t["sent",seq])rto_sample(t,now-t["sent",seq],500,60000,0)
}
function utp_tx_forget(t,seq){
	t["used"]-=t["len",seq];t["count"]--
	delete t["len",seq];delete t["type",seq];delete t["sent",seq];delete t["tries",seq]
	delete t["got",seq];delete t["due",seq];delete t["fast_done",seq]
}
function utp_tx_ack(t,h,p,now,arrival,    delta,span,i,seq,oldest,later){
	if(!t["capacity"] || t["failed"] || !utp_uint(now,9007199254740991) || now<t["clock"] || h["type"]>2)return 0
	if(arrival=="")arrival=now
	if(!utp_uint(arrival,now))return 0
	delta=utp_delta(h["ack"],t["ack"]);span=utp_delta(t["next"],(t["ack"]+1)%65536)
	if(delta>=32768 || delta>span)return 0
	for(i=1;i<=delta;i++)if(!(("sent",(t["ack"]+i)%65536) in t))return 0
	t["clock"]=now;t["acked"]=0;t["ack_rtt"]=-1;t["window"]=h["window"]
	if(!delta && h["type"]==2 && t["flight"]>0)t["dups"]++;else t["dups"]=0
	for(i=1;i<=delta;i++){
		seq=(t["ack"]+i)%65536;utp_tx_receipt(t,seq,arrival)
		utp_tx_forget(t,seq)
	}
	t["ack"]=h["ack"];delete t["fast"];oldest=-1;later=0
	for(i=1;i<=span-delta;i++){
		seq=(t["ack"]+i)%65536
		if(!(("sent",seq) in t))continue
		if(utp_sacked(h,p,seq))utp_tx_receipt(t,seq,arrival)
	}
	while(("len",(t["ack"]+1)%65536) in t && t["got",(t["ack"]+1)%65536]){
		seq=(t["ack"]+1)%65536;utp_tx_forget(t,seq);t["ack"]=seq
	}
	span=utp_delta(t["next"],(t["ack"]+1)%65536)
	for(i=1;i<=span;i++){
		seq=(t["ack"]+i)%65536
		if(!(("sent",seq) in t))continue
		if(oldest<0 && !t["got",seq])oldest=seq
		else if(oldest>=0 && t["got",seq])later++
	}
	if(oldest>=0 && ((later>=3 && !t["fast_done",oldest]) || t["dups"]>=3))t["fast"]=oldest
	if(t["ack_rtt"]>=0)t["rto"]=("srtt" in t)?rto_value(t,500,60000):1000
	return 1
}
# Returns a sequence to send, -1 to wait, -2 on failure; retries preserve payload.
function utp_tx_poll(t,now,cwnd,    i,seq,span,oldest,timeout){
	if(!t["capacity"] || t["failed"] || !utp_uint(now,9007199254740991) || now<t["clock"] || !utp_uint(cwnd,4294967295))return -2
	t["clock"]=now;t["loss"]=t["timeout"]=0
	span=utp_delta(t["next"],(t["ack"]+1)%65536);oldest=-1
	for(i=1;i<=span;i++){
		seq=(t["ack"]+i)%65536
		if(("sent",seq) in t && !t["got",seq]){oldest=seq;break}
	}
	if(oldest>=0){
		seq=oldest;timeout=now>=t["due",seq]
		if(timeout || (("fast" in t) && t["fast"]==seq)){
			if(t["tries",seq]>=10){t["failed"]=1;return -2}
			if(timeout){
				t["rto"]*=2;if(t["rto"]>60000)t["rto"]=60000
				for(i=1;i<=span;i++)t["due",(t["ack"]+i)%65536]=now+t["rto"]
			}
			t["tries",seq]++;t["sent",seq]=now;t["due",seq]=now+t["rto"]
			t["fast_done",seq]=1;delete t["fast"];t["dups"]=0;t["loss"]=1;t["timeout"]=timeout
			return seq
		}
	}
	for(i=1;i<=span;i++){
		seq=(t["ack"]+i)%65536
		if(("sent",seq) in t)continue
		if(t["flight"]+t["len",seq]>cwnd || t["flight"]+t["len",seq]>t["window"])return -1
		t["sent",seq]=now;t["tries",seq]=0;t["due",seq]=now+t["rto"];t["flight"]+=t["len",seq]
		return seq
	}
	return -1
}
