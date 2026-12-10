# Independent Binding TLVs; the caller adds MESSAGE-INTEGRITY using OpenSSL.
function u16(n){printf "%c%c",int(n/256)%256,n%256}
function u32(n){u16(int(n/65536));u16(n%65536)}
function octet(h,i){return 16*(index("0123456789abcdef",substr(h,i,1))-1)+index("0123456789abcdef",substr(h,i+1,1))-1}
BEGIN{
 if(username!~/^[A-Za-z0-9+\/]+:[A-Za-z0-9+\/]+$/||length(transaction)!=24||transaction~/[^0-9a-f]/)exit 1
 if(role!~/^(controlled|controlling|none)$/||length(tie)!=16||tie~/[^0-9a-f]/)exit 1
 n=length(username);pad=4*int((n+3)/4)
 u16(1);u16(4+pad+(priority?8:0)+(role!="none"?12:0)+(nominate?4:0)+(unknown?4:0)+24);u32(554869826)
 for(i=1;i<=24;i+=2)printf "%c",octet(transaction,i)
 u16(6);u16(n);printf "%s",username
 for(i=n;i<pad;i++)printf "%c",32
 if(priority){u16(36);u16(4);u32(1845494271)}
 if(role!="none"){
  u16(role=="controlled"?32809:32810);u16(8)
  for(i=1;i<=16;i+=2)printf "%c",octet(tie,i)
 }
 if(nominate){u16(37);u16(0)}
 if(unknown){u16(16384);u16(0)}
}
