function sctp_heartbeat(p,source,dest,tag,stamp,serial,target,    n){
	if(!uint(stamp,9007199254740991)||!uint(serial,4294967295)||!uint(target,4096)||target<32||target%4)return 0
	n=sctp_frame(p,source,dest,tag,4,target-12);if(!n)return 0
	be_put(p,15,20,2);be_put(p,17,1,2);be_put(p,19,16,2)
	be_put(p,21,stamp,8);be_put(p,29,serial,4)
	if(n>32){p[33]=132;be_put(p,35,n-32,2)}
	sctp_checksum(p,n);return n
}
