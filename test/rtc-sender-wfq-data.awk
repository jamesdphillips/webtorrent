function take_data(sid,size,count,    j,k,b){
	for(j=0;j<count;j++){
		check(sctp_rx_take(peer,sid,b)==size,"DATA message size and stream order")
		for(k=1;k<=size;k++)check(b[k]==(k+sid)%256,"exact DATA message byte")
	}
}
function contiguous(    i,h,tsn,sid,flags,active,last){
	last=9;active=-1
	for(i=1;i<=emitted;i++){
		h=trace[i,"hex"];if(hex_byte(h,25)!=0)continue
		tsn=trace[i,"tsn"];if(tsn<=last)continue
		check(tsn==last+1,"new DATA TSNs are consecutive");last=tsn
		sid=trace[i,"sid"];flags=trace[i,"flags"]%4
		if(flags>=2){check(active<0,"DATA starts only at message boundary");active=sid}
		check(active==sid,"DATA fragments cannot interleave streams")
		if(flags%2)active=-1
	}
	check(active<0,"every reliable DATA message terminates")
}
BEGIN{
	init(0)
	for(i=0;i<8;i++)queue(0,1024,128)
	for(i=0;i<8;i++)queue(2,1024,1024)
	drain();high=low=0
	for(i=1;i<=8;i++){if(trace[i,"sid"]==2)high++;else low++}
	check(high==7&&low==1,"DATA fallback serves weighted bytes rather than FIFO")
	contiguous();take_data(0,1024,8);take_data(2,1024,8)
	init(0)
	for(i=0;i<32;i++)queue(0,17,128)
	for(i=0;i<8;i++)queue(2,4096,1024)
	drain();first=0
	for(i=1;i<=emitted;i++)if(trace[i,"sid"]==2){first=i;break}
	check(first==31,"whole 4096-byte cost competes with 17-byte messages")
	for(i=first;i<first+4;i++)check(trace[i,"sid"]==2,"selected DATA message owns all four fragments")
	contiguous();take_data(0,17,32);take_data(2,4096,8)
	init(0);queue(0,4097,128)
	check(app_pump()==4&&aq[1,"sent"]==4096,"partial DATA crosses pump boundary")
	queue(2,17,65535)
	check(app_pump()==2&&trace[5,"sid"]==0&&trace[5,"flags"]==1&&trace[6,"sid"]==2,"late high-weight flow waits for DATA tail")
	acknowledge();drain();contiguous();take_data(0,4097,1);take_data(2,17,1)
	init(0)
	for(i=0;i<32;i++)queue(0,17+i,128)
	for(i=0;i<32;i++)queue(2,17+i,1024)
	check(aq["applications"]==64,"full application queue")
	drain();contiguous()
	for(i=0;i<32;i++){take_data(0,17+i,1);take_data(2,17+i,1)}
	check(!wq["count"]&&!tx["messages"]&&!peer["used"],"reordered full queue retires all ownership")
	print "PASS: DATA weighted byte shares, whole-message cost, contiguous fragments and late arrivals ("checks" checks)"
}
