function json_u4(j,b,    i,c,d,value){
	if(j["at"]+3>j["n"]){json_bad(j,"unicode");return -1}
	for(i=0;i<4;i++){
		c=b[j["at"]++]
		d=(c>=48&&c<=57?c-48:(c>=65&&c<=70?c-55:(c>=97&&c<=102?c-87:-1)))
		if(d<0){json_bad(j,"unicode");return -1}
		value=value*16+d
	}
	return value
}
function json_scalar(c){
	if(c<128)return sprintf("%02x",c)
	if(c<2048)return sprintf("%02x%02x",192+int(c/64),128+c%64)
	if(c<65536)return sprintf("%02x%02x%02x",224+int(c/4096),128+int(c/64)%64,128+c%64)
	return sprintf("%02x%02x%02x%02x",240+int(c/262144),128+int(c/4096)%64,128+int(c/64)%64,128+c%64)
}
function json_string(j,b,    c,low,text,chunk,part){
	j["at"]++
	while(j["at"]<=j["n"]){
		c=b[j["at"]++]
		if(c==34)return text chunk
		if(c<32){json_bad(j,"control");return ""}
		if(c==92){
			c=b[j["at"]++]
			if(c==117){
				c=json_u4(j,b);if(c<0)return ""
				if(c>=55296&&c<=56319){
					if(b[j["at"]++]!=92||b[j["at"]++]!=117){json_bad(j,"surrogate");return ""}
					low=json_u4(j,b)
					if(low<56320||low>57343){json_bad(j,"surrogate");return ""}
					c=65536+(c-55296)*1024+low-56320
				}else if(c>=56320&&c<=57343){json_bad(j,"surrogate");return ""}
				part=json_scalar(c)
			}else{
				if(c==98)c=8
				else if(c==102)c=12
				else if(c==110)c=10
				else if(c==114)c=13
				else if(c==116)c=9
				else if(c!=34&&c!=92&&c!=47){json_bad(j,"escape");return ""}
				part=sprintf("%02x",c)
			}
		}else part=sprintf("%02x",c)
		chunk=chunk part
		if(length(chunk)>=4096){text=text chunk;chunk=""}
	}
	json_bad(j,"string-eof");return ""
}
