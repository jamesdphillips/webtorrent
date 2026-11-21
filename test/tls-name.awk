function available(at,len){return at>0&&len>=0&&at+len-1<=last}
{for(i=1;i<=NF;i++)b[++n]=$i}
END{
    if(n<9||b[1]!=22||b[6]!=1)exit 1
    last=5+be_get(b,4,2)
    if(last>n||9+be_get(b,7,3)>last||!available(44,1))exit 1
    at=45+b[44]
    if(!available(at,2))exit 1
    at+=2+be_get(b,at,2)
    if(!available(at,1))exit 1
    at+=1+b[at]
    if(!available(at,2))exit 1
    stop=at+1+be_get(b,at,2);at+=2
    if(stop>last)exit 1
    while(at+3<=stop){
        type=be_get(b,at,2);len=be_get(b,at+2,2)
        if(at+3+len>stop)exit 1
        if(type==0){
            if(len<5||be_get(b,at+4,2)!=len-2||b[at+6]!=0||be_get(b,at+7,2)!=len-5)exit 1
            for(i=at+9;i<=at+3+len;i++)printf "%c",b[i]
            print "";exit 0
        }
        at+=4+len
    }
    exit 1
}
