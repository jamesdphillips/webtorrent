# Manifest rows are attribute number and hexadecimal bytes, before MESSAGE-INTEGRITY.
function turn_attribute(r,at,type,hex,    size,i){
	if(type<1||type>65535||type!=int(type)||hex!~/^([a-f0-9][a-f0-9])*$/)return 0
	size=length(hex)/2
	if(size>65535||at+4+int((size+3)/4)*4>65553)return 0
	be_put(r,at,type,2);be_put(r,at+2,size,2)
	for(i=1;i<=int((size+3)/4)*4;i++)r[at+3+i]=(i<=size?ice_hex_byte(hex,2*i-1):0)
	return at+4+int((size+3)/4)*4
}
BEGIN{
	if(method!~/^(1|3|4|6|7|8|9)$/||class!~/^[0-3]$/)exit 1
	if(integrity!~/^(no|yes|sha256|both)?$/||fingerprint!~/^(no|yes)?$/)exit 1
	at=ice_header(r,method+(class%2)*16+int(class/2)*256,transaction)
	if(!at)exit 1
}
{
	if(NF<1||NF>2||$1!~/^[0-9]+$/||$1==8||$1==28||$1==32808||++attributes>256){bad=1;next}
	next_at=turn_attribute(r,at,$1,$2)
	if(!next_at){bad=1;next}
	at=next_at
}
END{
	if(bad||!at)exit 1
	if(integrity=="sha256"||integrity=="both"){
		at=turn_attribute(r,at,28,"0000000000000000000000000000000000000000000000000000000000000000")
		if(!at)exit 1
	}
	if(integrity=="yes"||integrity=="both"){
		at=turn_attribute(r,at,8,"0000000000000000000000000000000000000000")
		if(!at)exit 1
	}
	if(fingerprint!="no"){
		fp=at;at=turn_attribute(r,at,32808,"00000000")
		if(!at)exit 1
	}
	be_put(r,3,at-21,2)
	if(fp)be_put(r,fp+4,xor32(crc32(r,fp-1,3988292384,0),1398035790),4)
	for(i=1;i<at;i++)printf "%c",r[i]
}
