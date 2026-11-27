{for(i=1;i<=NF;i++)b[++n]=$i}
END{
	for(at=1;at+3<=n;at+=size+4){
		size=b[at]+256*b[at+1]+65536*b[at+2]+16777216*b[at+3]
		if(size<16||at+size+3>n)break
		if(kind<0||b[at+16]==kind)count++
	}
	print count+0
}
