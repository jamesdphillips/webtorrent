# Input is already authenticated by the shared ICE packet filter.
{for(i=1;i<=NF;i++)b[++n]=$i}
END{
 if(!stun_layout(b,n,a)||be_get(b,1,2)!=1)exit 1
 at=a[6];if(!at||be_get(b,at+2,2)!=length(username))exit 1
 for(i=at+4;i<at+4+be_get(b,at+2,2);i++)name=name sprintf("%c",b[i])
 if(name!=username)exit 1
 for(type in a)if(type<32768&&type!=6&&type!=8&&type!=36&&type!=37)exit 1
 if((36 in a)&&be_get(b,a[36]+2,2)!=4)exit 1
 if((37 in a)&&be_get(b,a[37]+2,2)!=0)exit 1
 if(!stun_binding_reply(b,ip,port,r))exit 1
 for(i=1;i<=64;i++)printf "%c",r[i]
}
