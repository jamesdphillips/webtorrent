# Caller supplies the expected SHA-1/base64 Accept for its fresh request key.
function wsh_init(s,accept,    k){
	if(length(accept)!=28||substr(accept,28)!="="||substr(accept,1,27)~/[^A-Za-z0-9+\/]/||index("AEIMQUYcgkosw048",substr(accept,27,1))==0)return 0
	for(k in s)delete s[k]
	s["expected"]=accept;s["ready"]=1
	return 1
}
function wsh_bad(s,why){s["failed"]=why;return -1}
function wsh_trim(v){sub(/^[ \t]+/,"",v);sub(/[ \t]+$/,"",v);return v}
function wsh_field(s,    at,name,value,parts,n,i){
	if(s["field"]=="")return 1
	at=index(s["field"],":");name=tolower(substr(s["field"],1,at-1));value=wsh_trim(substr(s["field"],at+1))
	if(!at||name==""||name~/[^!#$%&'*+.^_`|~0-9a-z-]/)return wsh_bad(s,"field-name")
	if(name=="sec-websocket-accept"){
		if(s["accept"]++||value!=s["expected"])return wsh_bad(s,"accept")
	}else if(name=="upgrade"){
		if(s["upgrade"]++||tolower(value)!="websocket")return wsh_bad(s,"upgrade")
	}else if(name=="connection"){
		n=split(tolower(value),parts,",")
		for(i=1;i<=n;i++){
			parts[i]=wsh_trim(parts[i])
			if(parts[i]==""||parts[i]~/[^!#$%&'*+.^_`|~0-9a-z-]/)return wsh_bad(s,"connection")
			if(parts[i]=="upgrade")s["connection"]=1
		}
	}else if(name=="sec-websocket-extensions"||name=="sec-websocket-protocol")return wsh_bad(s,"unsolicited")
	s["field"]="";return 1
}
function wsh_line(s,    line){
	line=s["line"];s["line"]=""
	if(++s["lines"]>128)return wsh_bad(s,"header-count")
	if(s["lines"]==1){
		if(line!~/^HTTP\/1\.1 101 [\t -~]*$/)return wsh_bad(s,"status")
		return 0
	}
	if(line~/^[ \t]/){
		if(s["field"]=="")return wsh_bad(s,"fold")
		s["field"]=s["field"]" "wsh_trim(line);return 0
	}
	if(wsh_field(s)<0)return -1
	if(line!=""){s["field"]=line;return 0}
	if(!s["accept"]||!s["upgrade"]||!s["connection"])return wsh_bad(s,"missing")
	s["done"]=1;return 1
}
# Stop on 1 at the exact header boundary; remaining bytes belong to ws_byte.
function wsh_byte(s,b){
	if(s["failed"])return -1
	if(!s["ready"]||s["done"]||b<0||b>255||b!=int(b))return wsh_bad(s,"state")
	if(++s["bytes"]>16384)return wsh_bad(s,"header-size")
	if(s["cr"]){s["cr"]=0;if(b!=10)return wsh_bad(s,"crlf");return wsh_line(s)}
	if(b==13){s["cr"]=1;return 0}
	if(b==10||b==127||(b<32&&b!=9))return wsh_bad(s,"control")
	if(length(s["line"])>=4096)return wsh_bad(s,"line-size")
	s["line"]=s["line"]sprintf("%c",b);return 0
}
function wsh_eof(s){if(s["failed"])return -1;return s["done"]?1:wsh_bad(s,"eof")}
