# Long-term integrity; key derivation and digest comparison stay in OpenSSL.
{for(i=1;i<=NF;i++)b[++n]=$i}
END{
	attribute=(algorithm=="sha256"?28:8)
	if(!turn_layout(b,n,a)||!(attribute in a))exit 1
	if(mode=="auth"&&algorithm!="sha256"&&(28 in a))exit 1
	at=a[attribute];size=be_get(b,at+2,2)
	if(mode=="auth"&&(32808 in a)&&!stun_fingerprint(b,n,a))exit 1
	if(mode=="seal"){
		while((getline line<mac_file)>0){
			count=split(line,values)
			for(j=1;j<=count;j++){k++;if(k<=size)b[at+3+k]=values[j]}
		}
		close(mac_file);if(k!=(algorithm=="sha256"?32:20))exit 1
		if(32808 in a)be_put(b,a[32808]+4,xor32(crc32(b,a[32808]-1,3988292384,0),1398035790),4)
		for(i=1;i<=n;i++)printf "%c",b[i]
	}else{
		for(i=at+4;i<at+4+size;i++)printf "%c",b[i]>expected
		close(expected)
		be_put(b,3,at+size-17,2)
		for(i=1;i<at;i++)printf "%c",b[i]
	}
}
