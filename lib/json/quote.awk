# Binary tracker IDs are 20 Unicode characters in the range U+0000..U+00FF.
function json_id_quote(hex,    i,text){
	if(length(hex)!=40||hex~/[^0-9a-fA-F]/)return ""
	for(i=1;i<=40;i+=2)text=text"\\u00"tolower(substr(hex,i,2))
	return "\""text"\""
}
function json_hex_byte(hex,at){
	return 16*(index("0123456789abcdef",substr(hex,at,1))-1)+index("0123456789abcdef",substr(hex,at+1,1))-1
}
# The input is canonical UTF-8 hex from json_parse, not raw JSON source.
function json_id_decode(hex,    i,c,d,text){
	if(length(hex)>80||length(hex)%2||hex~/[^0-9a-f]/)return ""
	for(i=1;i<=length(hex);i+=2){
		c=json_hex_byte(hex,i)
		if(c>=128){
			if((c!=194&&c!=195)||i+3>length(hex))return ""
			d=json_hex_byte(hex,i+2);if(d<128||d>191)return ""
			c=(c-192)*64+d-128;i+=2
		}
		text=text sprintf("%02x",c)
	}
	return length(text)==40?text:""
}
function json_quote(b,n,    i,c,text,chunk,part){
	if(n<0||n>1048576||n!=int(n)||!utf8_valid(b,1,n))return ""
	for(i=1;i<=n;i++){
		c=b[i]
		if(c<32)part=sprintf("\\u%04x",c)
		else if(c==34||c==92)part="\\"sprintf("%c",c)
		else part=sprintf("%c",c)
		chunk=chunk part
		if(length(chunk)>=4096){text=text chunk;chunk=""}
	}
	return "\""text chunk"\""
}
