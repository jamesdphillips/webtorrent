function check(ok,label){checks++;if(!ok){print "FAIL: interleaved sender "label>"/dev/stderr";exit 1}}
function init(first,    i){
	check(sctp_isend_init(tx,first,131072,0)&&sctp_irx_init(rx,first,4,131072,8),"initial state")
	rx["pr"]=1;now=0
}
function fragment(m,sid,mid,u,fsn,last,byte,    b,n,flags){
	slot=pr_send_start(tx,m,1,now,0,sid,mid,!u,last)
	check(slot>=0,"late TSN allocation")
	flags=(fsn?0:2)+last+4*u;b[1]=byte
	n=sctp_idata(p,5001,5000,102,tx[slot,"tsn"],sid,mid,flags,(fsn?fsn:53),b,1)
	check(n==36&&sctp_valid(p,n,102)&&tx[slot,"wire"]==24,"I-DATA wire and congestion bytes")
	return n
}
function ack(time,    n){
	n=sctp_rx_sack(rx,p,5000,5001,101,1200)
	check(n&&sctp_valid(p,n,101),"SACK wire")
	return sctp_send_packet(tx,p,n,13,time)
}
