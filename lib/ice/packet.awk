{for(i=1;i<=NF;i++)b[++n]=$i}
END{
	if(!stun_layout(b,n,a)||!(8 in a)||!(32808 in a))exit 1
	kind=be_get(b,1,2)
	if(kind!=1&&kind!=257&&kind!=273)exit 1
	# This first ICE wire profile uses SHA-1; do not silently downgrade SHA-256.
	for(at=21;at<=n;at+=4+int((be_get(b,at+2,2)+3)/4)*4)if(be_get(b,at,2)==28)exit 1
	if(mode=="auth"&&!stun_fingerprint(b,n,a))exit 1
	if(mode=="seal"){
		while((getline line<mac_file)>0){
			count=split(line,values)
			for(j=1;j<=count;j++)b[a[8]+3+(++k)]=values[j]
		}
		close(mac_file)
		if(k!=20)exit 1
		be_put(b,a[32808]+4,xor32(crc32(b,a[32808]-1,3988292384,0),1398035790),4)
		for(i=1;i<=n;i++)printf "%c",b[i]
	}else{
		for(i=a[8]+4;i<a[8]+24;i++)printf "%c",b[i]>expected
		close(expected)
		if(!stun_hmac_input(b,n,a))exit 1
	}
}
