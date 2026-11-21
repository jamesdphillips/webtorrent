function ws_ipv4(text,    a,n,i){
	n=split(text,a,".");if(n!=4)return 0
	for(i=1;i<=4;i++)if(a[i]!~/^(0|[1-9][0-9]*)$/||a[i]+0>255)return 0
	return 1
}
function ws_groups(text,tail,    a,n,i,count){
	if(text=="")return 0
	n=split(text,a,":")
	for(i=1;i<=n;i++){
		if(index(a[i],".")){
			if(!tail||i!=n||!ws_ipv4(a[i]))return -1
			count+=2
		}else{
			if(length(a[i])<1||length(a[i])>4||a[i]~/[^0-9a-fA-F]/)return -1
			count++
		}
	}
	return count
}
function ws_ipv6(text,    at,left,right,rest){
	at=index(text,"::")
	if(!at)return ws_groups(text,1)==8
	rest=substr(text,at+2);if(index(rest,"::"))return 0
	left=ws_groups(substr(text,1,at-1),0);right=ws_groups(rest,1)
	return left>=0&&right>=0&&left+right<8
}
function ws_dns(text,    a,n,i){
	if(length(text)<1||length(text)>253)return 0
	if(text~/^[0-9.]+$/)return ws_ipv4(text)
	sub(/[.]$/,"",text);n=split(text,a,".")
	for(i=1;i<=n;i++)if(length(a[i])<1||length(a[i])>63||a[i]!~/^[A-Za-z0-9]([A-Za-z0-9-]*[A-Za-z0-9])?$/)return 0
	return 1
}
