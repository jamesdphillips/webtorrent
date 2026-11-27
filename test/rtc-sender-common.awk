function check(ok,label){checks++;if(!ok){print "FAIL: application sender "label>"/dev/stderr";exit 1}}
# These tests exercise the sender; association setup/reset and delivery are boundaries.
function app_reset_init(){return 1}
function app_reset_pump(){return 1}
function app_reset_tick(){}
function app_drain(){}
function app_reset_queued(sid){return aq["count"]>0}
function app_receive_release(sid){return sctp_rx_release(rx,sid)}
function app_incoming(sid){}
function app_consume(serial){return 0}
function app_notice(type,sid,ppid,b,n){return 1}
function channel_abort(reason){check(0,"unexpected abort "reason);return -1}
function channel_unrecognized(p,n,at){check(0,"unexpected chunk");return -1}
function init(mode,    key){
	array_clear(pmtu)
	for(key in aq)delete aq[key];for(key in channels)delete channels[key];for(key in pieces)delete pieces[key]
	for(key in schedule)delete schedule[key];for(key in trace)delete trace[key]
	association["idata"]=mode;peer_max=65536;association["state"]="ESTABLISHED";association["source"]=5001;association["dest"]=5000
	association["pr"]=1;association["window"]=131072;association["inbound"]=association["outbound"]=64
	first_tsn=10;now=0;peer_tag=102;dtls_client=1;emitted=0;drop=0
	aq["head"]=aq["send-head"]=1
	check(sctp_rx_init(rx,20,64,65536),"local receive state")
	check(app_peer_init(),"production sender initialization");tx["cwnd"]=131072
	check(mode?sctp_irx_init(peer,10,64,131072,128):sctp_rx_init(peer,10,64,65536),"receiver initialization")
}
function channel_emit(p,n,    f,i){
	check(sctp_valid(p,n,102),"emitted CRC and verification tag")
	emitted++;trace[emitted,"hex"]=bytes_hex(p,1,n)
	if(p[13]==4){array_clear(mtu_probe);for(i=1;i<=n;i++)mtu_probe[i]=p[i];return}
	if(p[13]==192||p[13]==194)return
	trace[emitted,"sid"]=be_get(p,21,2);trace[emitted,"flags"]=p[14];trace[emitted,"tsn"]=be_get(p,17,4)
	if(association["idata"]){
		check(p[13]==64&&sctp_idata_fields(p,n,13,f)>0,"production I-DATA header")
		trace[emitted,"mid"]=f["mid"];trace[emitted,"fsn"]=f["fsn"]+0;trace[emitted,"length"]=f["length"]
	}else check(p[13]==0,"DATA fallback header")
	if(drop==emitted)return
	check((association["idata"]?sctp_irx_put(peer,p,13,n):sctp_rx_put(peer,p,13,n))==1,"receiver stores production bytes")
}
function acknowledge(    p,n){
	n=sctp_rx_sack(peer,p,5000,5001,101,1200);now++
	check(n&&app_sack(p,n,13)>0,"production SACK frees queue ownership")
}
function drain(    round){
	for(round=0;round<128&&(aq["unsent"]||tx["count"]);round++){app_pump();acknowledge()}
	check(!aq["unsent"]&&!tx["count"]&&!aq["count"]&&!aq["bytes"],"queue and transmit slots drain")
}
function queue(sid,size,weight,    b,i){
	channels[sid]="open";channels[sid,"priority"]=weight
	for(i=1;i<=size;i++)b[i]=(i+sid)%256
	check(app_queue_put(b,size,sid,0,53,0),"production application enqueue")
}
