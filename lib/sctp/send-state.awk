function sctp_send_time(s,now){return s["ready"]&&!s["failed"]&&uint(now,9007199254680991)&&now>=s["clock"]}
function sctp_send_init(s,first,window,now){
	if(!uint(first,4294967295)||!uint(window,4294967295)||!uint(now,9007199254680991))return 0
	array_clear(s)
	s["ready"]=1;s["ack"]=u32_delta(first,1);s["next"]=first
	s["clock"]=now;s["rto"]=1000;s["window"]=s["advertised"]=window
	s["payload"]=1024;s["pmdcs"]=1040;s["cwnd"]=4160;s["ssthresh"]=4294967295;s["tail"]=63
	if(!window)s["probe-due"]=now+1000
	return 1
}
function sctp_send_oldest(s,    i,id){
	for(i=0;i<s["count"];i++){id=(s["head"]+i)%64;if(!s[id,"gap"]&&!s[id,"abandoned"])return id}
	return -1
}
function sctp_send_forget(s,id,    keys,n,i){
	pr_send_slot_free(s,id)
	n=split("tsn size wire gap marked inflight credited miss fast resent sent probe abandoned virtual attempts bound message",keys," ")
	for(i=1;i<=n;i++)delete s[id,keys[i]]
}
# Returns slot 0..63, or -1 if new DATA must wait. Caller retains immutable bytes.
function sctp_send_start(s,size,now,probe,    id){
	if(!sctp_send_time(s,now)||!uint(size,s["payload"])||!size||(probe!=0&&probe!=1)||s["count"]>=64||s["marked"]||s["timeout-hold"])return -1
	if(s["count"]&&s[(s["head"]+0)%64,"probe"])return -1
	s["clock"]=now;sctp_send_idle(s,now)
	if(s["flight"]>=s["cwnd"])return -1
	if(probe){if(s["count"]||s["advertised"]||s["window"]||now<s["probe-due"])return -1}
	else if(size>s["window"])return -1
	id=(s["tail"]+1)%64;s["tail"]=id;s["count"]++;s["active"]=1
	s[id,"tsn"]=s["next"];s["next"]=(s["next"]+1)%4294967296
	s[id,"size"]=size;s[id,"wire"]=16+4*s["idata"]+4*int((size+3)/4);s[id,"sent"]=now
	s[id,"probe"]=probe+0;s[id,"inflight"]=1;s["flight"]+=s[id,"wire"]
	s["window"]=(s["window"]>size?s["window"]-size:0);s["clock"]=now
	if(!s["due"])s["due"]=now+s["rto"]
	if(!("sample" in s)){s["sample"]=id;s["sample-sent"]=now}
	s["last-send"]=now;s["sent-any"]=1;s["idle-periods"]=0
	if(s["count"]>s["peak"])s["peak"]=s["count"]
	return id
}
# A same-path SCTP packet budget affects only future DATA chunks.
function sctp_send_mtu(s,n,    payload){
	if(!s["ready"]||s["failed"]||!uint(n,4096)||n<36||n%4)return 0
	payload=n-28-4*s["idata"];if(payload>1024)payload=1024
	s["payload"]=payload;s["pmdcs"]=16+4*s["idata"]+payload;return 1
}
