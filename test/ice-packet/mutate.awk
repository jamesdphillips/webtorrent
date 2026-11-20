{for(i=1;i<=NF;i++)b[++n]=$i}
END{
	if(!stun_layout(b,n,a))exit 1
	if(mode=="badmac")b[a[8]+4]=xor32(b[a[8]+4],1)
	else if(mode=="badfingerprint")b[n]=xor32(b[n],1)
	else if(mode=="priority")be_put(b,a[36]+4,0,4)
	else if(mode=="missing-role"){
		at=(a[32809]?a[32809]:a[32810])
		for(i=at;i<=n-12;i++)b[i]=b[i+12]
		n-=12
	}else{
		at=(mode=="after-role"||mode=="sha256"?a[32808]:a[8])
		len=(mode=="unknown"||mode=="nominate"?4:mode=="sha256"?36:12)
		for(i=n;i>=at;i--)b[i+len]=b[i]
		for(i=at;i<at+len;i++)b[i]=0
		type=(mode=="unknown"?16384:mode=="nominate"?37:mode=="sha256"?28:32810)
		be_put(b,at,type,2);be_put(b,at+2,len-4,2)
		n+=len
	}
	be_put(b,3,n-20,2)
	if(mode!="badfingerprint")be_put(b,n-3,xor32(crc32(b,n-8,3988292384,0),1398035790),4)
	for(i=1;i<=n;i++)printf "%c",b[i]
}
