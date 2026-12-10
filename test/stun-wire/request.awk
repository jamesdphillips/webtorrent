# Independent RFC 5769-style request, excluding the MESSAGE-INTEGRITY TLV.
function u16(v){printf "%c%c",int(v/256)%256,v%256}
function u32(v){u16(int(v/65536));u16(v%65536)}
function hexbyte(h,i){return 16*(index("0123456789abcdef",substr(h,i,1))-1)+index("0123456789abcdef",substr(h,i+1,1))-1}
BEGIN{
	if(username!~/^[A-Za-z0-9+\/]+:[A-Za-z0-9+\/]+$/||length(username)>513||length(transaction)!=24||transaction~/[^0-9a-f]/)exit 1
	if(role!="controlled"&&role!="controlling")exit 1
	n=length(username);padded=4*int((n+3)/4)
	u16(1);u16(4+padded+8+12+24+(software?20:0));u32(554869826)
	for(i=1;i<=24;i+=2)printf "%c",hexbyte(transaction,i)
	if(software){u16(32802);u16(16);printf "STUN test client"}
	u16(36);u16(4);u32(1845494271)
	u16(role=="controlled"?32809:32810);u16(8)
	for(i=1;i<=16;i+=2)printf "%c",hexbyte("932ff9b151263b36",i)
	u16(6);u16(n);printf "%s",username
	for(i=n;i<padded;i++)printf "%c",32
}
