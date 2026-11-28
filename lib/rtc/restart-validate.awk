FNR==1{side++}
function decimal(text){sub(/^0+/,"",text);return text==""?"0":text}
function greater(a,b){return length(a)!=length(b)?length(a)>length(b):"x"a>"x"b}
function bounded(text){return text~/^[0-9]+$/&&!greater(decimal(text),"9223372036854775807")}
{sub(/\r$/,"")}
/^o=/{
	if(++origins[side]!=1||NF!=6||!bounded($2)||!bounded($3))bad=1
	session[side]=decimal($2);version[side]=decimal($3)
}
/^m=/{m[side]=$0;media[side]++}
/^c=/{c[side]=$0}
/^a=mid:/{mid[side]=substr($0,7)}
/^a=fingerprint:sha-256 /{
	value=$2;gsub(/:/,"",value);value=tolower(value)
	if(length(value)!=64||value!~/^[a-f0-9]+$/||++fingerprints[side]!=1)bad=1
	pin[side]=value
}
/^a=fingerprint:/&&!/^a=fingerprint:sha-256 /{bad=1}
/^a=tls-id:/{tls[side]=substr($0,10);if(++tls_count[side]!=1||length(tls[side])<20||length(tls[side])>255||tls[side]!~/^[A-Za-z0-9+\/_-]+$/)bad=1}
/^a=setup:/{setup[side]=substr($0,9);if(++setup_count[side]!=1)bad=1}
/^a=sctp-port:/{port[side]=substr($0,13)}
/^a=ice-options:/{
 count=split(substr($0,15),terms,/ +/)
 for(i=1;i<=count;i++)if(terms[i]!=""){options[side,terms[i]]=1;option_keys[terms[i]]=1}
}
/^a=ice-pacing:/{pacing[side]=substr($0,14)}
/^a=ice-lite$/{lite[side]=1}
END{
 if(change=="update"){
  if(pacing[1]!=pacing[2]||lite[1]!=lite[2])exit 1
  for(key in option_keys)if(options[1,key]!=options[2,key])exit 1
 }

	if(bad||side!=2||origins[1]!=1||origins[2]!=1||"x"session[1]!="x"session[2]||!greater(version[2],version[1])||media[1]!=1||media[2]!=1||mid[1]!=mid[2]||pin[1]==""||pin[2]=="")exit 1
 if(setup_count[2]!=1||setup[2]!~/^(active|passive|actpass)$/||(kind=="answer"&&setup[2]=="actpass"))exit 1
 next_client=(setup[2]=="actpass"?client:setup[2]=="passive"?"yes":"no")
 changed=(pin[1]!=pin[2]||(tls[1]!=""&&tls[2]!=""&&tls[1]!=tls[2])||next_client!=client||((tls[1]==""||tls[2]=="")&&(m[1]!=m[2]||c[1]!=c[2])))
 if(identity_plan!="")print changed+0,next_client>identity_plan
}
