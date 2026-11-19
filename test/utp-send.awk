function check(ok,label){if(!ok){print "FAIL: " label > "/dev/stderr";exit 1}}
function ack(cum,window,mask,now,arrival,    i,n){
	h["type"]=2;h["id"]=1;h["time"]=0;h["delay"]=0;h["window"]=window;h["seq"]=1;h["ack"]=cum
	h["sack_len"]=(mask?4:0)
	for(i=1;i<=4;i++){h["sack",i]=mask%256;mask=int(mask/256)}
	n=utp_encode(h,data,0,p);check(n && utp_decode(p,n,h),"ACK vector")
	return utp_tx_ack(t,h,p,now,arrival)
}
BEGIN{
	check(utp_tx_queue(t,4,0)==-1 && utp_tx_poll(t,0,0)==-2 && !ack(0,10,0,0),"uninitialized sender rejects operations")
	check(utp_tx_init(t,65535,100,40,0),"initialize")
	for(i=0;i<5;i++)check(utp_tx_queue(t,0,10)==(65535+i)%65536,"queue across wrap")
	for(i=0;i<4;i++)check(utp_tx_poll(t,0,40)==(65535+i)%65536,"four packets in flight")
	check(t["flight"]==40 && utp_tx_poll(t,1,40)==-1,"window bound")
	check(ack(65534,40,7,10) && t["flight"]==10 && t["acked"]==30,"three later SACKs")
	check(utp_tx_poll(t,10,40)==65535 && t["loss"] && !t["timeout"] && t["tries",65535]==1,"fast retransmit oldest hole")
	check(utp_tx_poll(t,10,40)==3 && t["flight"]==20,"new data after SACK credit")
	old=t["used"]
	check(!ack(4,100,0,11) && t["used"]==old && t["window"]==40,"future ACK cannot poison window")
	check(ack(65535,40,0,11) && t["ack"]==2 && t["count"]==1 && t["used"]==10,"SACKed prefix releases after gap ACK")
	check(ack(3,100,0,12) && t["count"]==0 && t["flight"]==0 && t["used"]==0,"all data released")
	check(utp_tx_init(t,0,100,10,0),"timer initialize")
	check(utp_tx_queue(t,0,10)==0 && utp_tx_queue(t,0,10)==1,"timer queue")
	check(utp_tx_poll(t,0,100)==0 && utp_tx_poll(t,0,100)==-1,"peer credit bound")
	check(utp_tx_poll(t,999,100)==-1 && utp_tx_poll(t,1000,100)==0 && t["timeout"] && t["rto"]==2000,"timeout and backoff")
	check(ack(0,0,0,1100) && !("srtt" in t) && t["ack_rtt"]==50 && t["rto"]==1000,"ACK progress ends backoff without sampling retries")
	check(utp_tx_poll(t,1100,100)==-1 && ack(0,10,0,1200),"zero window and update")
	check(utp_tx_poll(t,1200,100)==1 && ack(1,10,0,1400) && t["srtt"]==200 && t["rto"]==600 && t["ack_rtt"]==200,"fresh RTT sample and delay bound")
	check(utp_tx_queue(t,1,0)==2 && utp_tx_queue(t,0,1)==-1,"FIN blocks subsequent DATA")
	check(utp_tx_poll(t,1400,0)==2 && ack(2,10,0,1500) && t["count"]==0,"zero-payload FIN consumes sequence")
	check(utp_tx_init(t,0,10,0,0) && utp_tx_queue(t,4,0)==0 && utp_tx_poll(t,0,0)==0,"SYN can start with zero byte credit")
	for(i=1;i<=10;i++)check(utp_tx_poll(t,t["due",0],0)==0,"bounded SYN retries")
	check(t["rto"]==60000 && utp_tx_poll(t,t["due",0],0)==-2 && t["failed"],"retry limit")
	check(utp_tx_init(t,0,10,10,0) && utp_tx_queue(t,0,10)==0 && utp_tx_queue(t,0,1)==-1,"bounded queued bytes")
	check(!ack(0,100,0,1) && t["count"]==1 && t["window"]==10,"unsent packet cannot be cumulatively ACKed")
	check(utp_tx_poll(t,0,10)==0 && ack(0,10,0,100),"successful initial ACK")
	check(utp_tx_poll(t,99,10)==-2,"clock regression")
	check(utp_tx_init(t,0,10,10,0) && utp_tx_queue(t,0,1)==0 && utp_tx_poll(t,100,10)==0,"arrival-time setup")
	check(!ack(0,10,0,500,501) && ack(0,10,0,500,130) && t["srtt"]==30 && t["ack_rtt"]==30 && t["clock"]==500,"ACK arrival excludes application processing from RTT without rewinding clock")
}
