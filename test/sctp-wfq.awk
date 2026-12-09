function check(ok,label){checks++;if(!ok){print "FAIL: weighted scheduler "label>"/dev/stderr";exit 1}}
function absolute(n){return n<0?-n:n}
BEGIN{
	sctp_wfq_init(s);check(sctp_wfq_pick(s)==-1,"empty scheduler")
	for(sid=0;sid<4;sid++){weight[sid]=128*2^sid;check(sctp_wfq_offer(s,sid,1024,weight[sid]),"WebRTC priority head")}
	for(i=0;i<15000;i++){
		sid=sctp_wfq_pick(s);check(sid>=0&&sctp_wfq_pick(s)==sid,"selection is stable before transmission")
		check(sctp_wfq_sent(s,sid),"commit selected head");bytes[sid]+=1024
		check(sctp_wfq_offer(s,sid,1024,weight[sid]),"replace head after transmission")
	}
	for(sid=0;sid<4;sid++)check(absolute(bytes[sid]-1024000*2^sid)<=1024,"1:2:4:8 byte shares without starvation")
	sctp_wfq_init(s);size[0]=17;size[1]=1024;weight[0]=128;weight[1]=1024;bytes[0]=bytes[1]=0
	for(sid=0;sid<2;sid++)check(sctp_wfq_offer(s,sid,size[sid],weight[sid]),"unequal packet lengths")
	for(i=0;i<10000;i++){
		sid=sctp_wfq_pick(s);check(sctp_wfq_sent(s,sid),"unequal-size commit");bytes[sid]+=size[sid]
		check(sctp_wfq_offer(s,sid,size[sid],weight[sid]),"unequal-size replacement")
	}
	check(bytes[0]>0&&bytes[1]>0&&absolute(bytes[1]-8*bytes[0])<=8192,"shares follow bytes rather than packet counts")
	sctp_wfq_init(s)
	check(sctp_wfq_offer(s,0,1,1)&&sctp_wfq_offer(s,1,1,65535),"extreme valid weights")
	for(i=0;i<65537&&sctp_wfq_pick(s)==1;i++)check(sctp_wfq_sent(s,1)&&sctp_wfq_offer(s,1,1,65535),"high-weight service remains bounded")
	check(i>=65534&&i<=65536&&sctp_wfq_pick(s)==0&&sctp_wfq_sent(s,0),"minimum weight still receives its byte share")
	sctp_wfq_init(s)
	check(sctp_wfq_offer(s,2,1024,256)&&sctp_wfq_offer(s,1,1024,256)&&sctp_wfq_pick(s)==1,"deterministic equal-weight tie")
	check(!sctp_wfq_sent(s,2)&&sctp_wfq_pick(s)==1,"failed allocation cannot spend another stream's service")
	check(sctp_wfq_cancel(s,1)&&sctp_wfq_pick(s)==2&&sctp_wfq_sent(s,2),"cancelled head earns no service")
	for(i=0;i<1000;i++)check(sctp_wfq_offer(s,2,1024,256)&&sctp_wfq_sent(s,2),"only active stream uses capacity")
	check(sctp_wfq_offer(s,1,1024,256)&&sctp_wfq_offer(s,2,1024,256)&&sctp_wfq_pick(s)==1,"idle stream returns without accumulated credit")
	check(sctp_wfq_sent(s,1)&&sctp_wfq_offer(s,1,1024,256)&&sctp_wfq_pick(s)==2,"returning stream cannot burst ahead of active head")
	sctp_wfq_init(s)
	for(sid=0;sid<64;sid++)check(sctp_wfq_offer(s,sid,1,65535),"bounded active streams")
	check(!sctp_wfq_offer(s,64,1,1)&&!sctp_wfq_offer(s,0,1,1)&&s["count"]==64,"full scheduler and duplicate head preserve state")
	for(sid=0;sid<64;sid++)check(sctp_wfq_sent(s,sid),"equal tags drain by stream number")
	keys=0;for(key in s)keys++
	check(!s["count"]&&keys==2&&sctp_wfq_pick(s)==-1,"no metadata survives retired heads")
	check(!sctp_wfq_offer(s,65535,1,1)&&!sctp_wfq_offer(s,0,0,1)&&!sctp_wfq_offer(s,0,65537,1)&&!sctp_wfq_offer(s,0,1,0)&&!sctp_wfq_offer(s,0,1,65536)&&!sctp_wfq_offer(s,0,1.5,1),"invalid bounds")
	check(sctp_wfq_offer(s,0,65536,128)&&sctp_wfq_sent(s,0),"whole DATA message cost fits")
	check(!sctp_wfq_sent(s,-1)&&!sctp_wfq_cancel(s,0)&&!s["count"],"empty commit and cancel preserve state")
	print "PASS: weighted byte shares, packet lengths, idle return, cancellation, stable selection and bounded state ("checks" checks)"
}
