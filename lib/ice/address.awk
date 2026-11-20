function host_v4(text,    parts,i,out) {
	if(split(text,parts,".")!=4)return ""
	for(i=1;i<=4;i++){
		if(parts[i]!~/^[0-9]+$/||parts[i]>255||length(parts[i])>3||(length(parts[i])>1&&substr(parts[i],1,1)=="0"))return ""
		out=out sprintf("%02x",parts[i])
	}
	return out
}
function host_v6(text,    zones,sides,left,right,nl,nr,i,out,at,v4) {
	if(split(text,zones,"%")>2||zones[1]==""||(index(text,"%")&&zones[2]=="")||(zones[2]!=""&&zones[2]!~/^[A-Za-z0-9_.-]+$/))return ""
	text=tolower(zones[1])
	if(index(text,".")){
		at=match(text,/[^:]+$/);v4=host_v4(substr(text,at))
		if(v4=="")return ""
		text=substr(text,1,at-1) substr(v4,1,4) ":" substr(v4,5,4)
	}
	if(text!~/^[a-f0-9:]+$/||split(text,sides,"::")>2)return ""
	if(index(text,"::")){
		nl=(sides[1]==""?0:split(sides[1],left,":"));nr=(sides[2]==""?0:split(sides[2],right,":"))
		if(nl+nr>=8)return ""
	}else{nl=split(text,left,":");nr=0;if(nl!=8)return ""}
	for(i=1;i<=nl;i++){if(left[i]==""||length(left[i])>4)return "";out=out substr("0000",1,4-length(left[i])) left[i]}
	for(i=nl+nr;i<8;i++)out=out "0000"
	for(i=1;i<=nr;i++){if(right[i]==""||length(right[i])>4)return "";out=out substr("0000",1,4-length(right[i])) right[i]}
	return out
}
function host_same_prefix(a,b,bits,    n,remainder,x,y) {
	n=int(bits/4);remainder=bits%4
	if(substr(a,1,n)!=substr(b,1,n))return 0
	if(!remainder)return 1
	x=index("0123456789abcdef",substr(a,n+1,1))-1;y=index("0123456789abcdef",substr(b,n+1,1))-1
	return int(x/2^(4-remainder))==int(y/2^(4-remainder))
}
function host_unicast(family,hex,    first) {
	if(family==4){
		if(length(hex)!=8||hex!~/^[a-f0-9]+$/)return 0
		first=index("0123456789abcdef",substr(hex,1,1))-1
		return substr(hex,1,2)!="00"&&substr(hex,1,2)!="7f"&&first<14
	}
	return family==6&&length(hex)==32&&hex~/^[a-f0-9]+$/&&substr(hex,1,24)!="000000000000000000000000"&&substr(hex,1,24)!="00000000000000000000ffff"&&substr(hex,1,2)!="ff"&&substr(hex,1,3)!~/^fe[c-f]$/
}
