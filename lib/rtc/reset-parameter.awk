function sr_uint(n,max){return n>=0&&n<=max&&n==int(n)}
function sr_pair(a,b){return (a==13&&b==14)||(a==17&&b==18)||(a==16&&(b==13||b==16))}
function sr_length(d,k,    type,count,i,len){
	type=d[k,"type"];count=d[k,"count"]+0
	if(type<13||!sr_uint(type,18)||!sr_uint(d[k,"seq"],4294967295))return 0
	if(type==13||type==14){
		if(!sr_uint(count,2038))return 0
		for(i=1;i<=count;i++)if(!sr_uint(d[k,i],65534))return 0
		if(type==13&&(!sr_uint(d[k,"response"],4294967295)||!sr_uint(d[k,"last"],4294967295)))return 0
		return (type==13?16:8)+2*count
	}
	if(type==15)return 8
	if(type==16){
		if(!sr_uint(d[k,"result"],4294967295)||(d[k,"tsns"]!=0&&d[k,"tsns"]!=1))return 0
		if(d[k,"tsns"]&&(!sr_uint(d[k,"sender"],4294967295)||!sr_uint(d[k,"receiver"],4294967295)))return 0
		return d[k,"tsns"]?20:12
	}
	return sr_uint(d[k,"add"],65535)?12:0
}
function sr_parameter(p,at,len,d,k,    type,i,count){
	type=be_get(p,at,2);d[k,"type"]=type
	if(type<13||type>18)return 0
	if(type==13||type==14){
		count=(len-(type==13?16:8))/2
		if(count<0||count!=int(count))return -1
		d[k,"count"]=count
		for(i=1;i<=count;i++)d[k,i]=be_get(p,at+(type==13?16:8)+2*(i-1),2)
	}else if((type==15&&len!=8)||(type==16&&len!=12&&len!=20)||(type>=17&&len!=12))return -1
	d[k,"seq"]=be_get(p,at+4,4)
	if(type==13){d[k,"response"]=be_get(p,at+8,4);d[k,"last"]=be_get(p,at+12,4)}
	if(type==16){
		d[k,"result"]=be_get(p,at+8,4);d[k,"tsns"]=(len==20)
		if(len==20){d[k,"sender"]=be_get(p,at+12,4);d[k,"receiver"]=be_get(p,at+16,4)}
	}
	if(type>=17)d[k,"add"]=be_get(p,at+8,2)
	return 1
}
function sr_put_parameter(p,at,d,k,len,    type,i){
	type=d[k,"type"];be_put(p,at,type,2);be_put(p,at+2,len,2);be_put(p,at+4,d[k,"seq"],4)
	if(type==13){be_put(p,at+8,d[k,"response"],4);be_put(p,at+12,d[k,"last"],4)}
	if(type==13||type==14)for(i=1;i<=d[k,"count"];i++)be_put(p,at+(type==13?16:8)+2*(i-1),d[k,i],2)
	if(type==16){
		be_put(p,at+8,d[k,"result"],4)
		if(d[k,"tsns"]){be_put(p,at+12,d[k,"sender"],4);be_put(p,at+16,d[k,"receiver"],4)}
	}
	if(type>=17)be_put(p,at+8,d[k,"add"],2)
}
