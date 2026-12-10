# Independent short-term authentication input and mapped response checks.
function bxor(a,c,    bit,v){for(bit=1;a||c;bit*=2){if(a%2!=c%2)v+=bit;a=int(a/2);c=int(c/2)}return v+0}
function word(at){return 256*b[at]+b[at+1]}
function wide(at){return 65536*word(at)+word(at+2)}
function hex(at,len,    i,s){for(i=at;i<at+len;i++)s=s sprintf("%02x",b[i]);return s}
{for(i=1;i<=NF;i++)b[++n]=$i}
END{
	if(n<60||word(1)!=257||word(3)!=n-20||wide(5)!=554869826||hex(9,12)!=transaction)exit 1
	for(at=21;at<=n;at+=4+4*int((len+3)/4)){
		if(at+3>n)exit 1
		type=word(at);len=word(at+2);if(at+3+len>n)exit 1
		if(type==8){if(mi||len!=20)exit 1;mi=at}
		if(type==32808){if(fp||len!=4||at+7!=n)exit 1;fp=at}
		if(type==32){
			if(mapped||b[at+4]!=0)exit 1
			family=b[at+5];if((family!=1&&family!=2)||len!=(family==1?8:20))exit 1
			mapped=at;mport=bxor(word(at+6),8466)
			for(i=0;i<(family==1?4:16);i++)address=address sprintf("%02x",bxor(b[at+8+i],b[5+i]))
		}
	}
	if(at!=n+1||!mi||!fp||fp!=mi+24||!mapped)exit 1
	crc=4294967295
	for(i=1;i<fp;i++){
		crc=bxor(crc,b[i]);for(j=0;j<8;j++)crc=crc%2?bxor(int(crc/2),3988292384):int(crc/2)
	}
	if(bxor(bxor(crc,4294967295),1398035790)!=wide(fp+4))exit 1
	if(mode=="fields"){print (family==1?4:6),address,mport;exit}
	if(mode!="integrity"||expected=="")exit 1
	for(i=mi+4;i<mi+24;i++)printf "%c",b[i]>expected
	close(expected);b[3]=int((mi+3)/256);b[4]=(mi+3)%256
	for(i=1;i<mi;i++)printf "%c",b[i]
}
