function turn_xor_encode(endpoint,transaction,    e,b,i,width,out,hex){
	if(!ice_endpoint_valid(endpoint)||!ice_header(b,1,transaction))return ""
	split(endpoint,e,":");width=(e[1]==4?4:16)
	out=sprintf("00%02x%04x",(e[1]==4?1:2),xor32(e[3],8466))
	for(i=1;i<=width;i++)out=out sprintf("%02x",xor32(ice_hex_byte(e[2],2*i-1),b[i+4]))
	return out
}
function turn_xor_decode(b,a,type,    mapped,port,address,i,hex){
	if(!(type in a))return ""
	mapped[32]=a[type];port=stun_mapped(b,mapped,address)
	if(port<1)return ""
	for(i=1;i<=(address[0]==1?4:16);i++)hex=hex sprintf("%02x",address[i])
	return ice_endpoint((address[0]==1?4:6),hex,port,0)
}
