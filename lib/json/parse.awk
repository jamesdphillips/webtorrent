# Strings and member names are canonical UTF-8 hex, including embedded NUL.
# Inputs, state and tree must be distinct arrays. Failure clears the tree.
function json_parse(j,b,n,t,    k,id){
	for(k in j)delete j[k]
	for(k in t)delete t[k]
	if(n<1||n>1048576||n!=int(n)||!utf8_valid(b,1,n))return json_bad(j,"input")
	j["n"]=n;j["at"]=1
	id=json_value(j,b,t,0);json_space(j,b)
	if(!id||j["at"]!=n+1){
		if(!j["error"])json_bad(j,"trailing")
		for(k in t)delete t[k]
		return 0
	}
	return id
}
function json_bad(j,why){if(!j["error"])j["error"]=why;return 0}
function json_space(j,b,    c){
	while(j["at"]<=j["n"]){
		c=b[j["at"]];if(c!=32&&c!=9&&c!=10&&c!=13)break
		j["at"]++
	}
}
function json_value(j,b,t,depth,    id,c,end,key,child,count,text,word,i){
	json_space(j,b)
	if(depth>32||j["nodes"]>=2048)return json_bad(j,"resource")
	if(j["at"]>j["n"])return json_bad(j,"value")
	id=++j["nodes"];c=b[j["at"]]
	if(c==123||c==91){
		t[id,"type"]=(c==123?"object":"array");end=(c==123?125:93)
		j["at"]++;json_space(j,b)
		if(b[j["at"]]==end){j["at"]++;t[id,"size"]=0;return id}
		while(1){
			if(c==123){
				if(b[j["at"]]!=34)return json_bad(j,"name")
				key=json_string(j,b);if(j["error"])return 0
				if((id SUBSEP "key" SUBSEP key) in t)return json_bad(j,"duplicate")
				json_space(j,b)
				if(b[j["at"]++]!=58)return json_bad(j,"colon")
			}
			child=json_value(j,b,t,depth+1);if(!child)return 0
			t[id,"item",++count]=child
			if(c==123)t[id,"key",key]=child
			json_space(j,b)
			if(b[j["at"]]==end){j["at"]++;t[id,"size"]=count;return id}
			if(b[j["at"]++]!=44)return json_bad(j,"separator")
			json_space(j,b)
		}
	}
	if(c==34){
		t[id,"type"]="string";t[id,"value"]=json_string(j,b)
		return j["error"]?0:id
	}
	if(c==45||(c>=48&&c<=57)){
		while(j["at"]<=j["n"]){
			c=b[j["at"]]
			if(!((c>=48&&c<=57)||c==45||c==43||c==46||c==69||c==101))break
			text=text sprintf("%c",c);j["at"]++
			if(length(text)>128)return json_bad(j,"number-size")
		}
		if(text!~/^-?(0|[1-9][0-9]*)(\.[0-9]+)?([eE][+-]?[0-9]+)?$/)return json_bad(j,"number")
		t[id,"type"]="number";t[id,"value"]=text;return id
	}
	word=(c==116?"true":(c==102?"false":(c==110?"null":"")))
	if(word=="")return json_bad(j,"value")
	for(i=1;i<=length(word);i++)text=text sprintf("%c",b[j["at"]++])
	if(text!=word)return json_bad(j,"literal")
	t[id,"type"]=word;return id
}
