# DATA and I-DATA share payload validation, framing, padding and checksums.
function sctp_user_packet(r,source,dest,tag,tsn,sid,seq,value,data,n,flags,mode,    header,size,i){
	if(mode!=0&&mode!=1)return 0
	header=16+4*mode
	if(n<1||!uint(n,4084-header)||!uint(sid,65535)||!uint(seq,mode?4294967295:65535)||!uint(value,4294967295)||!uint(flags,15))return 0
	for(i=1;i<=n;i++)if(!(i in data)||!uint(data[i],255))return 0
	if(!tag||!uint(tsn,4294967295))return 0
	size=sctp_frame(r,source,dest,tag,(mode?64:0),header+n);if(!size)return 0
	r[14]=flags
	be_put(r,17,tsn,4);be_put(r,21,sid,2);be_put(r,23+2*mode,seq,2+2*mode);be_put(r,25+4*mode,value,4)
	for(i=1;i<=n;i++)r[28+4*mode+i]=data[i]
	sctp_checksum(r,size);return size
}
function sctp_data(r,source,dest,tag,tsn,sid,seq,ppid,data,n){return sctp_user_packet(r,source,dest,tag,tsn,sid,seq,ppid,data,n,3,0)}
function sctp_sack(r,source,dest,tag,tsn,window) {
	if(!tag||!uint(tsn,4294967295)||!uint(window,4294967295)||!sctp_frame(r,source,dest,tag,3,16))return 0
	be_put(r,17,tsn,4); be_put(r,21,window,4)
	sctp_checksum(r,28)
	return 28
}
