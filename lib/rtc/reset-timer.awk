# The caller adds error-increment to the association/path timeout counters.
function sr_tick(s,now,errors){
	if(!sr_time(s,now)||!sr_uint(errors,4294967295))return -1
	s["clock"]=now;s["error-increment"]=0
	if(!s["pending"]||!s["due"]||now<s["due"])return 0
	if(!s["in-progress"]){
		if(errors>=10){s["failed"]=1;s["due"]=0;return -1}
		s["error-increment"]=1
	}
	s["retries"]++;s["rto"]*=2;if(s["rto"]>60000)s["rto"]=60000
	s["due"]=0;s["emit"]=1;return 1
}
function sr_response(s,seq,result,now){
	if(!sr_time(s,now)||!sr_uint(seq,4294967295)||!sr_uint(result,4294967295)||!s["pending"]||!s["wire-size"]||seq!=s["seq"])return 0
	s["clock"]=now
	if(result==6){s["in-progress"]=1;s["emit"]=0;s["due"]=now+s["rto"];return 2}
	s["pending"]=s["emit"]=s["due"]=0;s["complete"]=1;s["result"]=result
	s["apply-outgoing"]=(s["type"]==13&&(result==0||result==1))
	return 1
}
# A peer outgoing request acknowledges the matching response sequence (E1).
function sr_implicit(s,seq,now){return sr_response(s,seq,1,now)}
# Call after applying successful SSN reset or handling denial, before new DATA.
function sr_finish(s){
	if(!s["complete"])return 0
	s["complete"]=s["apply-outgoing"]=0;return 1
}
