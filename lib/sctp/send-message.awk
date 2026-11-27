# Message metadata survives cumulative ACK of an unfinished transmitted prefix.
function pr_send_init(s,first,window,now){if(!sctp_send_init(s,first,window,now))return 0;s["pr"]=1;return 1}
function sctp_isend_init(s,first,window,now){if(!pr_send_init(s,first,window,now))return 0;s["idata"]=1;s["pmdcs"]=1044;s["cwnd"]=4176;return 1}
function pr_send_queue(s,m,policy,value,now){
	if((!s["pr"]&&policy!=0)||!sctp_send_time(s,now)||!sctp_send_uint(m,127)||(("m",m,"policy") in s)||s["messages"]>=128)return 0
	if(!sctp_send_uint(policy,2)||!sctp_send_uint(value,4294967295)||(!policy&&value)||now+value>9007199254740991)return 0
	s["clock"]=now;s["m",m,"policy"]=policy;s["m",m,"value"]=value;s["m",m,"queued"]=now;s["messages"]++
	return 1
}
function pr_send_expired(s,m,now){return s["m",m,"policy"]==2&&now>=s["m",m,"queued"]+s["m",m,"value"]}
# -2: abandoned; -1: wait/invalid; otherwise an immutable DATA slot 0..63.
function pr_send_start(s,m,size,now,probe,sid,seq,ordered,last,    slot,building){
	if(!sctp_send_time(s,now)||!(("m",m,"policy") in s)||!sctp_send_uint(size,1024)||!size||(probe!=0&&probe!=1)||!sctp_send_uint(sid,65534)||!sctp_send_uint(seq,(s["idata"]?4294967295:65535))||(ordered!=0&&ordered!=1)||(last!=0&&last!=1))return -1
	if(s["m",m,"cancelled"])return -2
	if(s["m",m,"finished"])return -1
	if(pr_send_expired(s,m,now)){pr_send_cancel(s,m,now);return -2}
	building="building" (s["idata"]?SUBSEP sid:"")
	if((building in s)&&s[building]&&s[building]!=m+1)return -1
	if(s["m",m,"started"]&&(sid!=s["m",m,"sid"]||seq!=s["m",m,"seq"]||ordered!=s["m",m,"ordered"]))return -1
	slot=sctp_send_start(s,size,now,probe);if(slot<0)return -1
	s[slot,"bound"]=1;s[slot,"message"]=m;s["m",m,"issued"]++
	s["m",m,"started"]=1;s["m",m,"sid"]=sid;s["m",m,"seq"]=seq;s["m",m,"ordered"]=ordered
	s["m",m,"finished"]=last
	if(last)delete s[building];else s[building]=m+1
	return slot
}
function pr_send_slot_free(s,slot,    m){
	if(!s[slot,"bound"])return
	m=s[slot,"message"];s["m",m,"issued"]--
}
function pr_send_close(s,m,    keys,i,n){
	if(!(("m",m,"policy") in s)||!s["m",m,"finished"]||s["m",m,"issued"]||s["m",m,"tail"])return 0
	n=split("policy value queued started sid seq ordered issued finished cancelled tail",keys," ")
	for(i=1;i<=n;i++)delete s["m",m,keys[i]]
	s["messages"]--;return 1
}
