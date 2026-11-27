# SCTP byte codec, RFC 9260. No association state or retransmission logic yet.
function crc32c(bytes,n,zero_checksum) {
	return crc32(bytes,n,2197175160,zero_checksum)
}
function sctp_checksum(bytes,n,    crc,i) {
	crc=crc32c(bytes,n,1)
	for (i=9; i<=12; i++) { bytes[i]=crc%256; crc=int(crc/256) }
}
function sctp_valid(bytes,n,tag,    i,crc,at,len,count) {
	if (n<16 || n>65535 || n%4) return 0
	for (i=1; i<=n; i++)
		if (!(i in bytes) || bytes[i]<0 || bytes[i]>255 || bytes[i]!=int(bytes[i])) return 0
	if (tag>=0 && be_get(bytes,5,4)!=tag) return 0
	crc=0
	for (i=12; i>=9; i--) crc=crc*256+bytes[i]
	if (crc!=crc32c(bytes,n,1)) return 0
	at=13; count=0
	while (at<=n) {
		len=be_get(bytes,at+2,2)
		if (len<4 || at+len-1>n) return 0
		at+=int((len+3)/4)*4; count++
	}
	return (at==n+1) ? count : 0
}
function sctp_frame(bytes,source,dest,tag,type,len,    i,n){
	if(!uint(source,65535)||!source||!uint(dest,65535)||!dest||!uint(tag,4294967295)||!uint(type,255)||!uint(len,4084)||len<4)return 0
	n=12+4*int((len+3)/4)
	for(i in bytes)delete bytes[i]
	for(i=1;i<=n;i++)bytes[i]=0
	be_put(bytes,1,source,2);be_put(bytes,3,dest,2);be_put(bytes,5,(type==1?0:tag),4)
	bytes[13]=type;be_put(bytes,15,len,2);return n
}
function sctp_init(bytes,source,dest,tag,tsn) {
	if(!tag||!uint(tsn,4294967295)||!sctp_frame(bytes,source,dest,tag,1,20))return 0
	be_put(bytes,17,tag,4); be_put(bytes,21,65536,4)
	be_put(bytes,25,64,2); be_put(bytes,27,64,2)
	be_put(bytes,29,tsn,4); sctp_checksum(bytes,32)
	return 32
}
function dtls_emit(bytes,n,    i,value) {
	if (n<1 || n>4096) return 0
	value=n
	for (i=0; i<4; i++) { printf "%c",value%256; value=int(value/256) }
	for (i=1; i<=n; i++) printf "%c",bytes[i]
	return 1
}
