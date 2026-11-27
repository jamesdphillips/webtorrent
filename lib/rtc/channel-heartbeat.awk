# One DTLS path: idle liveness, not SCTP address verification.
function channel_hb_next(){return hb["last"]+30000+int(tx["rto"]*(0.5+(local_tag+hb["serial"])%1001/1000))}
function channel_hb_init(){array_clear(hb);hb["last"]=now;hb["serial"]=first_tsn;hb["tsn"]=tx["next"];hb["next"]=channel_hb_next()}
function channel_hb_tick(    n){
	if(association["state"]!~/^(ESTABLISHED|SHUTDOWN-PENDING|SHUTDOWN-RECEIVED)$/)return
	if(tx["next"]!=hb["tsn"]){hb["tsn"]=tx["next"];hb["last"]=now;hb["next"]=channel_hb_next()}
	if(hb["pending"]&&now>=hb["due"]){
		hb["pending"]=0
		if(++tx["errors"]>10){channel_abort("peer timeout");return}
		tx["rto"]*=2;if(tx["rto"]>60000)tx["rto"]=60000
		hb["last"]=now;hb["next"]=channel_hb_next()
	}
	if(hb["pending"]||now<hb["next"])return
	n=sctp_frame(r,association["source"],association["dest"],peer_tag,4,20)
	be_put(r,17,1,2);be_put(r,19,16,2);be_put(r,21,now,8)
	hb["serial"]=(hb["serial"]+1)%4294967296;be_put(r,29,hb["serial"],4)
	hb["token"]=bytes_hex(r,17,16);hb["sent"]=now;hb["due"]=now+tx["rto"];hb["pending"]=1
	sctp_checksum(r,n);channel_emit(r,n)
}
function channel_hb_receive(p,at,    len,pos,size,n,i){
	len=be_get(p,at+2,2)
	if(len<8||len>4084||be_get(p,at+4,2)!=1)return 0
	for(pos=at+4;pos<at+len;pos+=4*int((size+3)/4)){
		size=be_get(p,pos+2,2);if(size<4||pos+size>at+len)return 0
	}
	if(p[at]==5){
		if(!hb["pending"]||len!=20||bytes_hex(p,at+4,16)!=hb["token"])return 0
		hb["pending"]=0
		if(!tx["count"])tx["errors"]=0
		if(now>hb["sent"])rto_sample(tx,now-hb["sent"],1000,60000,1)
		hb["last"]=now;hb["next"]=channel_hb_next();return 1
	}
	n=sctp_frame(r,association["source"],association["dest"],peer_tag,5,len)
	for(i=4;i<len;i++)r[13+i]=p[at+i]
	sctp_checksum(r,n);channel_emit(r,n);return 1
}
