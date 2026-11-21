# Positive: packet to send; -2: graceful receipt of COMPLETE; -1: timer failure.
function shutdown_settings(s,now,rto){
	if(!assoc_time(now)||now+300000>9007199254740991||now<s["clock"]||rto<=0||rto>60000)return 0
	s["clock"]=now;s["sh-rto"]=(rto<1000?1000:int(rto)+(rto>int(rto)))
	s["sh-guard"]=now+300000;s["sh-limit"]=10;s["sh-retries"]=0;s["sh-due"]=0
	return 1
}
function shutdown_open(s,now,rto){
	if(s["state"]!="ESTABLISHED"||!shutdown_settings(s,now,rto))return 0
	s["state"]="SHUTDOWN-PENDING";return 1
}
function shutdown_arm(s,now){s["clock"]=now;s["sh-due"]=now+s["sh-rto"];s["sh-retries"]=0}
function shutdown_step(s,now,pending,cum,out,    type,n){
	if(!assoc_time(now)||now<s["clock"]||pending)return 0
	if(s["state"]=="SHUTDOWN-PENDING")type=7
	else if(s["state"]=="SHUTDOWN-RECEIVED")type=8
	else return 0
	n=shutdown_packet(s,type,cum,-1,out);if(!n)return 0
	s["state"]=(type==7?"SHUTDOWN-SENT":"SHUTDOWN-ACK-SENT")
	shutdown_arm(s,now);return n
}
function shutdown_alive(s,now){
	if(assoc_time(now)&&now>=s["clock"]&&s["state"]=="SHUTDOWN-SENT")shutdown_arm(s,now)
}
function shutdown_receive(s,p,n,at,now,pending,cum,rto,out,    type,state,size){
	if(!assoc_time(now)||now<s["clock"]||!(type=shutdown_chunk(s,p,n,at)))return 0
	state=s["state"]
	if(type==8&&state=="CLOSED")return shutdown_packet(s,14,0,be_get(p,5,4),out)
	if(type==7){
		if(state=="ESTABLISHED"){
			if(!shutdown_settings(s,now,rto))return 0
		}else if(state!="SHUTDOWN-PENDING"&&state!="SHUTDOWN-SENT"&&state!="SHUTDOWN-RECEIVED"&&state!="SHUTDOWN-ACK-SENT")return 0
		s["state"]="SHUTDOWN-RECEIVED";s["clock"]=now
		return shutdown_step(s,now,pending,cum,out)
	}
	if(type==8&&(state=="SHUTDOWN-SENT"||state=="SHUTDOWN-ACK-SENT")){
		size=shutdown_packet(s,14,0,-1,out);if(!size)return 0
		s["state"]="CLOSED";s["clock"]=now;s["sh-due"]=0;s["sh-complete"]=1;s["sh-final-sent"]=1;return size
	}
	if(type==14&&state=="SHUTDOWN-ACK-SENT"){
		s["state"]="CLOSED";s["clock"]=now;s["sh-due"]=0;s["sh-complete"]=1;return -2
	}
	return 0
}
function shutdown_tick(s,now,cum,out,    type,n){
	if(!assoc_time(now)||now<s["clock"])return -1
	s["clock"]=now
	if(s["state"]!~/^SHUTDOWN-/)return 0
	if(now>=s["sh-guard"]){s["state"]="CLOSED";s["sh-due"]=0;return -1}
	if(s["state"]=="SHUTDOWN-SENT")type=7
	else if(s["state"]=="SHUTDOWN-ACK-SENT")type=8
	else return 0
	if(now<s["sh-due"])return 0
	if(s["sh-retries"]>=s["sh-limit"]){s["state"]="CLOSED";s["sh-due"]=0;return -1}
	n=shutdown_packet(s,type,cum,-1,out);if(!n)return -1
	s["sh-retries"]++;s["sh-rto"]*=2;if(s["sh-rto"]>60000)s["sh-rto"]=60000
	s["sh-due"]=now+s["sh-rto"];return n
}
