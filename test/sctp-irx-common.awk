function check(ok,why){if(!ok){print "FAIL: " why>"/dev/stderr";exit 1}checks++}
function receive(s,t,sid,mid,flags,value,byte,count,    p,b,i,n){
	for(i=1;i<=count;i++)b[i]=byte
	n=sctp_idata(p,5000,5000,1,t,sid,mid,flags,value,b,count)
	check(n&&sctp_valid(p,n,1),"I-DATA CRC/tag")
	return sctp_irx_put(s,p,13,n)
}
function sack(s,cum,credit,start,end,    p,n){
	n=sctp_rx_sack(s,p,5000,5000,1,1200)
	check(n&&sctp_valid(p,n,1),"SACK CRC/tag")
	check(be_get(p,17,4)==cum&&be_get(p,21,4)==credit,"SACK cumulative receipt/credit")
	if(start)check(be_get(p,25,2)==1&&be_get(p,29,2)==start&&be_get(p,31,2)==end,"SACK retained gaps")
	else check(!be_get(p,25,2),"SACK no gaps")
}
