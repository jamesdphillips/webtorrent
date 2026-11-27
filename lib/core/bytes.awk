# Shared byte and CRC operations. Call with LC_ALL=C.
function xor32(a,b,    bit,value) {
	bit=1;value=0
	while(a||b){
		if(a%2!=b%2) value+=bit
		a=int(a/2); b=int(b/2); bit*=2
	}
	return value
}
function crc32(bytes,n,poly,zero_checksum,    crc,i,j,byte,value) {
	crc=4294967295
	for(i=1;i<=n;i++){
		byte=(zero_checksum&&i>=9&&i<=12) ? 0 : bytes[i]
		byte=xor32(crc%256,byte)
		if(!((poly,byte) in crc32_cache)){
			value=byte
			for(j=0;j<8;j++)value=(value%2)?xor32(int(value/2),poly):int(value/2)
			crc32_cache[poly,byte]=value
		}
		crc=xor32(int(crc/256),crc32_cache[poly,byte])
	}
	return 4294967295-crc
}
function be_put(bytes,at,value,width,    i) {
	for(i=width-1;i>=0;i--){
		bytes[at+i]=value%256; value=int(value/256)
	}
}
function be_get(bytes,at,width,    i,value) {
	value=0
	for(i=0;i<width;i++) value=value*256+bytes[at+i]
	return value
}
# Unsigned 32-bit serial distance; callers supply bounded words.
function u32_delta(a,b){return (a-b+4294967296)%4294967296}
function uint(n,max){return n>=0&&n<=max&&n==int(n)}
function hex_byte(hex,at) {
	return (index("0123456789abcdef",tolower(substr(hex,at,1)))-1)*16+index("0123456789abcdef",tolower(substr(hex,at+1,1)))-1
}
function bytes_hex(b,at,n,    out,i) {
	for(i=0;i<n;i++)out=out sprintf("%02x",b[at+i])
	return out
}
function array_clear(a,    key){for(key in a)delete a[key]}
