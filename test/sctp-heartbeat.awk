function check(ok,why){checks++;if(!ok){print "FAIL: heartbeat codec "why>"/dev/stderr";exit 1}}
function reject(source,dest,tag,stamp,serial,target){
	array_clear(p);p[1]=99
	check(!sctp_heartbeat(p,source,dest,tag,stamp,serial,target),"invalid inputs rejected")
	check(p[1]==99&&!(2 in p),"rejection leaves output untouched")
}
BEGIN{
	for(i=1;i<=length(legacy)/2;i++)old[i]=hex_byte(legacy,2*i-1)
	check(sctp_valid(old,32,-1)==1&&old[13]==4,"saved legacy wire")
	source=be_get(old,1,2);dest=be_get(old,3,2);tag=be_get(old,5,4)
	stamp=be_get(old,21,8);serial=be_get(old,29,4)
	n=sctp_heartbeat(p,source,dest,tag,stamp,serial,32)
	check(n==32&&bytes_hex(p,1,n)==legacy,"exact legacy heartbeat bytes")
	count=split("32 36 40 512 1024 1056 1120 1192 1200 4092 4096",sizes," ")
	for(j=1;j<=count;j++){
		target=sizes[j]+0;n=sctp_heartbeat(p,source,dest,tag,stamp,serial,target)
		check(n==target&&sctp_valid(p,n,tag)==(n==32?1:2),"requested size and checksum")
		check(p[13]==4&&!p[14]&&be_get(p,15,2)==20,"minimum heartbeat chunk")
		check(be_get(p,17,2)==1&&be_get(p,19,2)==16&&be_get(p,21,8)==stamp&&be_get(p,29,4)==serial,"opaque token retained")
		if(n>32){
			check(p[33]==132&&!p[34]&&be_get(p,35,2)==n-32,"PAD type, flags and length")
			for(i=37;i<=n;i++)check(!p[i],"zero PAD bytes")
		}
	}
	for(i=1;i<=7;i++){
		bad=(i==1?-1:i==2?0:i==3?28:i==4?33:i==5?4097:i==6?4100:"32x")
		reject(source,dest,tag,stamp,serial,bad)
	}
	reject(0,dest,tag,stamp,serial,32);reject(source,65536,tag,stamp,serial,32)
	reject(source,dest,-1,stamp,serial,32);reject(source,dest,tag,-1,serial,32)
	reject(source,dest,tag,9007199254740992,serial,32)
	reject(source,dest,tag,stamp,4294967296,32);reject(source,dest,tag,stamp,1.5,32)
	n=sctp_heartbeat(p,source,dest,tag,9007199254740991,4294967295,36)
	check(n==36&&sctp_valid(p,n,tag)==2&&be_get(p,21,8)==9007199254740991&&be_get(p,29,4)==4294967295,"opaque integer limits")
	print "PASS: legacy heartbeat bytes, padded probe sizes, checksums, opaque fields and atomic argument rejection ("checks" checks)"
}
