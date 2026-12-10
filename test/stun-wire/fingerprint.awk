# IEEE CRC-32 and STUN FINGERPRINT, independent of production codecs.
function bxor(a,c,    bit,v){for(bit=1;a||c;bit*=2){if(a%2!=c%2)v+=bit;a=int(a/2);c=int(c/2)}return v+0}
function u32(v){printf "%c%c%c%c",int(v/16777216)%256,int(v/65536)%256,int(v/256)%256,v%256}
{for(i=1;i<=NF;i++)b[++n]=$i}
END{
	if(n<44||n>65547)exit 1
	b[3]=int((n-12)/256);b[4]=(n-12)%256
	crc=4294967295
	for(i=1;i<=n;i++){
		crc=bxor(crc,b[i])
		for(j=0;j<8;j++)crc=crc%2?bxor(int(crc/2),3988292384):int(crc/2)
		printf "%c",b[i]
	}
	printf "%c%c%c%c",128,40,0,4
	u32(bxor(bxor(crc,4294967295),1398035790))
}
