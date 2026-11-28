function channel_mtu(){return pmtu["ready"]?pmtu["mtu"]:1200}
function channel_pmtu_path(epoch,minimum,base,maximum){
 if(minimum<36||!(pmtu["ready"]?sctp_pmtu_path(pmtu,minimum,base,maximum,epoch,now):sctp_pmtu_init(pmtu,minimum,base,maximum,epoch,now)))return 0
 pmtu["ack"]=tx["ack"];pmtu["loss"]=tx["timeouts"]
 hb["pending"]=0;hb["last"]=now;hb["next"]=channel_hb_next()
 sctp_send_mtu(tx,pmtu["mtu"]);tx["cwnd"]=4*tx["pmdcs"];tx["ssthresh"]=4294967295;tx["partial"]=0;return 1
}
function channel_pmtu_tick(    n,id){
 if(!pmtu["ready"]||association["state"]!="ESTABLISHED")return
 if(tx["ack"]!=pmtu["ack"]||!tx["count"]||!tx["advertised"]){pmtu["ack"]=tx["ack"];pmtu["loss"]=tx["timeouts"]}
 if(pmtu["state"]~/^SEARCH/&&tx["timeouts"]-pmtu["loss"]>=3&&sctp_send_oldest(tx)>=0){sctp_pmtu_restart(pmtu,now);pmtu["loss"]=tx["timeouts"]}
 n=sctp_pmtu_tick(pmtu,now);if(n<0)exit 1
 sctp_send_mtu(tx,pmtu["mtu"])
 if(!n)return
 id=sctp_pmtu_probe(pmtu,n,now);if(!id)exit 1
 hb["serial"]=(hb["serial"]+1)%4294967296
 if(!sctp_heartbeat(r,association["source"],association["dest"],peer_tag,now,hb["serial"],n))exit 1
 pmtu["nonce"]=bytes_hex(r,17,16)
 printf "%.0f %.0f %.0f %d\n",pmtu["epoch"],id,wire_emitted+1,n>pmtu_probe;close(pmtu_probe)
 channel_emit(r,n)
}
function channel_pmtu_ack(p,at,len,    file){
 if(association["state"]!="ESTABLISHED"||!pmtu["ready"]||len!=20||bytes_hex(p,at+4,16)!=pmtu["nonce"]||!sctp_pmtu_ack(pmtu,pmtu["epoch"],pmtu["pending"],now))return 0
 file=pmtu_probe ".confirmed";print pmtu["epoch"],pmtu["mtu"],pmtu["mtu-wire"]>file;close(file)
 sctp_send_mtu(tx,pmtu["mtu"]);return 1
}
