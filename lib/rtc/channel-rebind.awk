function channel_begin(){
 if(!sctp_tx_init(tx,first_tsn,65536,now))return 0
		if(!app_init())return 0
		started=1;stage="init"
  if(!local_port||!peer_port){
   association["source"]=local_port;association["dest"]=peer_port;association["clock"]=now
   association["state"]="CLOSED";association["disabled"]=1;stage="disabled";return 1
  }
		if(association_mode=="passive"){
			if(!assoc_listen(association,local_port,peer_port,65535,65535,now,pr_enabled,reset_enabled,idata_enabled))return 0
		}else{
			handshake_size=assoc_start(association,handshake,local_port,peer_port,local_tag,first_tsn,65535,65535,now,pr_enabled,reset_enabled,idata_enabled)
			if(!handshake_size)return 0
			channel_emit(handshake,handshake_size)
		}
 return 1
}
function channel_retire(    sid,ids,count,i){
 if(association["state"]!="CLOSED"||(!association["sh-complete"]&&!association["disabled"])||channel_shutdown_pending()||rx["used"])return 0
 for(sid in channels)if(sid~/^[0-9]+$/)ids[++count]=sid
 for(i=1;i<=count;i++)if(!app_channel_closed(ids[i]))return 0
 return !channels["count"]
}
function channel_rebind_control(source,dest,tag,tsn,maximum){
 if(association["state"]!="CLOSED"||(!association["sh-complete"]&&!association["disabled"])||channel_shutdown_pending()||rx["used"]||channels["count"]||inbox["count"]||pending!="")return 0
 if(source!~/^[1-9][0-9]*$/||dest!~/^[1-9][0-9]*$/||tag!~/^[1-9][0-9]*$/||tsn!~/^(0|[1-9][0-9]*)$/||maximum!~/^[1-9][0-9]*$/)return 0
 if(!uint(source,65535)||!source||!uint(dest,65535)||!dest||!uint(tag,4294967295)||!tag||tag==local_tag||!uint(tsn,4294967295)||!uint(maximum,65536)||!maximum)return 0
 local_port=source;peer_port=dest;local_tag=tag;first_tsn=tsn;peer_max=maximum
 array_clear(association);array_clear(handshake);array_clear(rx);array_clear(aq);array_clear(pieces)
 array_clear(channels);array_clear(receive_streams);array_clear(schedule);array_clear(wq)
 array_clear(reset);array_clear(hb);array_clear(pmtu);array_clear(cookie_packet);array_clear(cookie_payload)
 receive_stream_count=peer_tag=peer_tsn=rx_ready=opened=sent=0
 return channel_begin()
}
