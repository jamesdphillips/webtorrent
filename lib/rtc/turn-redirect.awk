function turn_plain_address(b,a,type,    at,width,port,i,hex){
	at=a[type];if(!at||b[at+4]||b[at+5]!~/^[12]$/)return ""
	width=(b[at+5]==1?4:16)
	if(be_get(b,at+2,2)!=width+4||(port=be_get(b,at+6,2))<1)return ""
	for(i=1;i<=width;i++)hex=hex sprintf("%02x",b[at+7+i])
	return ice_endpoint((width==4?4:6),hex,port,0)
}
function turn_domain(b,at,len,    i,text,labels,n,label){
	if(len<1||len>255)return ""
	for(i=0;i<len;i++){
		label=sprintf("%c",b[at+i]);if(label!~/^[A-Za-z0-9.-]$/)return ""
		text=text tolower(label)
	}
	sub(/\.$/,"",text);if(text~/^[0-9.]+$/)return "";n=split(text,labels,".")
	for(i=1;i<=n;i++)if(length(labels[i])<1||length(labels[i])>63||labels[i]!~/^[a-z0-9]([a-z0-9-]*[a-z0-9])?$/)return ""
	return text
}
