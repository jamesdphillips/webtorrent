# Relative finish tags avoid an ever-growing virtual clock. One head per stream.
function sctp_wfq_init(s,    key){for(key in s)delete s[key];s["ready"]=1;s["count"]=0}
function sctp_wfq_offer(s,sid,size,weight){
	if(!s["ready"]||!sctp_uint(sid,65534)||!sctp_uint(size,1024)||!size||!sctp_uint(weight,65535)||!weight)return 0
	sid+=0
	if((sid in s)||s["count"]>=64)return 0
	s[sid]=size/weight;s["count"]++;return 1
}
function sctp_wfq_pick(s,    sid,best){
	best=-1
	for(sid in s)if(sid~/^[0-9]+$/&&(best<0||s[sid]<s[best]||(s[sid]==s[best]&&sid+0<best)))best=sid+0
	return best
}
function sctp_wfq_cancel(s,sid){
	if(!sctp_uint(sid,65534))return 0
	sid+=0;if(!(sid in s))return 0
	delete s[sid];s["count"]--;return 1
}
# Commit only after transmission credit and TSN allocation succeed.
function sctp_wfq_sent(s,sid,    step,key){
	if(sid<0||sid!=sctp_wfq_pick(s))return 0
	step=s[sid]
	for(key in s)if(key~/^[0-9]+$/){s[key]-=step;if(s[key]<0)s[key]=0}
	return sctp_wfq_cancel(s,sid)
}
