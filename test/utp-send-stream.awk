function stream_check(ok,label){if(!ok){print "FAIL: stream: " label > "/dev/stderr";exit 1}}
function stream_header(h,type,seq,ack,window){
	h["type"]=type;h["id"]=1;h["time"]=0;h["delay"]=0
	h["seq"]=seq;h["ack"]=ack;h["window"]=window;h["sack_len"]=0
}
BEGIN{
	first=65500;packets=4096;queued=received=dropped=lost_ack=retries=0
	stream_check(utp_tx_init(tx,first,512,128,0) && utp_rx_init(rx,first,128),"initialize")
	stream_check(utp_init(session,0,0,128),"session")
	session["phase"]="connected"
	for(tick=1;tick<=100000;tick++){
		now=tick*10;reply=0
		while(queued<packets && tx["count"]<16){
			stream_check(utp_tx_queue(tx,0,16)==(first+queued)%65536,"sequence allocation")
			queued++
		}
		if(queued==packets && !("fin" in tx))stream_check(utp_tx_queue(tx,1,0)>=0,"queue FIN")
		seq=utp_tx_poll(tx,now,128);stream_check(seq!=-2,"retry limit")
		if(seq>=0){
			ordinal=utp_delta(seq,first)
			if(!tx["tries",seq] && (ordinal%17==0 || tx["type",seq]==1)){dropped++}
			else{
				if(tx["tries",seq])retries++
				for(i=1;i<=16;i++)payload[i]=(ordinal*16+i-1)%256
				stream_header(header,tx["type",seq],seq,0,128)
				n=utp_encode(header,payload,tx["len",seq],wire)
				stream_check(n && utp_decode(wire,n,decoded),"DATA wire")
				stream_check(utp_rx_put(rx,decoded,wire,n)>=0,"receiver admission")
				reply=1
			}
		}
		n=utp_rx_take(rx,output,13)
		if(n>0)reply=1
		for(i=1;i<=n;i++){
			stream_check(output[i]==received%256,"ordered immutable bytes")
			received++
		}
		stream_check(rx["used"]<=128 && tx["used"]<=512 && tx["flight"]>=0,"byte bounds")
		if(reply){
			stream_check(utp_rx_header(rx,session,header,2,now*1000),"ACK header")
			n=utp_encode(header,payload,0,wire)
			stream_check(n && utp_decode(wire,n,decoded),"ACK wire")
			if(tick%11==0 || (rx["eof"] && !lost_fin_ack++))lost_ack++
			else stream_check(utp_tx_ack(tx,decoded,wire,now),"ACK accepted")
		}
		if(rx["eof"] && !rx["ready"] && !tx["count"])break
	}
	stream_check(tick<=100000 && received==packets*16,"stream completes")
	stream_check(dropped>200 && lost_ack>200 && lost_fin_ack>1 && retries>dropped,"repeated DATA, ACK, and final FIN/ACK loss")
	stream_check(utp_rx_take(rx,output,1)==-1 && tx["flight"]==0 && !tx["used"],"EOF and released storage")
	print "PASS: uTP 64 KiB stream across sequence wrap, repeated DATA/ACK loss, slow reads, bounded credit, and FIN"
}
