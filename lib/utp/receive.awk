function utp_rx_init(r,first,capacity,    key){
	if(!utp_uint(first,65535) || !utp_uint(capacity,65536) || !capacity)return 0
	for(key in r)delete r[key]
	r["ack"]=(first+65535)%65536;r["capacity"]=capacity
	r["used"]=r["ready"]=r["head"]=r["tail"]=0
	return 1
}
function utp_rx_forget(r,seq,    i){
	for(i=1;i<=r["len",seq];i++)delete r["b",seq,i]
	r["used"]-=r["len",seq];delete r["len",seq]
}
# Decoded, source-bound DATA/FIN: 1 retained, 2 duplicate, 0 no room/window, -1 invalid.
function utp_rx_put(r,h,p,n,    seq,len,delta,i,t,free){
	seq=h["seq"];len=h["size"]
	if(!r["capacity"] || (h["type"]!=0 && h["type"]!=1) || h["body"]<21 || h["body"]+len-1>n)return -1
	delta=utp_delta(seq,r["ack"])
	if(!delta || delta>=32768 || (("len",seq) in r))return 2
	if(r["eof"] || delta>1024 || len>r["capacity"])return 0
	if("fin" in r){
		if(h["type"]==1 && seq!=r["fin"])return -1
		if(utp_delta(seq,r["fin"])<32768 && seq!=r["fin"])return 0
	}
	free=r["capacity"]-r["used"]
	if(h["type"]==1){
		for(i=delta+1;i<=1024;i++){
			t=(r["ack"]+i)%65536
			if(("len",t) in r)free+=r["len",t]
		}
	}
	if(len>free)return 0
	if(h["type"]==1){
		for(i=delta+1;i<=1024;i++){
			t=(r["ack"]+i)%65536
			if(("len",t) in r)utp_rx_forget(r,t)
		}
		r["fin"]=seq
	}
	r["len",seq]=len;r["used"]+=len
	for(i=1;i<=len;i++)r["b",seq,i]=p[h["body"]+i-1]
	while(("len",(r["ack"]+1)%65536) in r){
		t=(r["ack"]+1)%65536
		for(i=1;i<=r["len",t];i++){
			r["q",r["tail"]]=r["b",t,i];delete r["b",t,i]
			r["tail"]=(r["tail"]+1)%r["capacity"];r["ready"]++
		}
		delete r["len",t];r["ack"]=t
		if(("fin" in r) && t==r["fin"]){r["eof"]=1;break}
	}
	return 1
}
# Bytes, 0 while waiting, -1 at EOF after buffered bytes, -2 for an invalid limit.
function utp_rx_take(r,out,limit,    key,i,count){
	for(key in out)delete out[key]
	if(!utp_uint(limit,65536) || !limit)return -2
	count=(limit<r["ready"]?limit:r["ready"])
	for(i=1;i<=count;i++){
		out[i]=r["q",r["head"]];delete r["q",r["head"]]
		r["head"]=(r["head"]+1)%r["capacity"]
	}
	r["ready"]-=count;r["used"]-=count
	return count?count:(r["eof"]?-1:0)
}
function utp_rx_header(r,s,h,type,now,    i,delta,at){
	if(!r["capacity"] || !utp_header(s,h,type,now))return 0
	s["ack"]=h["ack"]=r["ack"];s["space"]=h["window"]=r["capacity"]-r["used"]
	h["sack_len"]=0
	for(i=1;i<=128;i++)h["sack",i]=0
	for(delta=2;delta<=1024;delta++)if(("len",(r["ack"]+delta)%65536) in r){
		at=int((delta-2)/8)+1;h["sack",at]+=2^((delta-2)%8)
		h["sack_len"]=int((at+3)/4)*4
	}
	return 1
}
