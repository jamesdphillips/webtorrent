function raw(node,    at){for(at=b_start[node];at<=b_end[node];at++)printf "%c",b_bytes[at]}
END{
	root=b_parse(0);info=b_field[root,"info"]
	if(action=="layers"){
		piece=b_uint(b_field[info,"piece length"]);base=0
		while(piece>16384){piece/=2;base++}
		layers=b_field[root,"piece layers"]
		for(i=1;i<=b_count[layers];i++){
			hash=b_hex(b_key[layers,i]);value=b_item[layers,i]
			print hash,base
			for(j=0;j<b_length[value];j++)printf "%c",b_bytes[b_at[value]+j] > (dir "/" hash)
			close(dir "/" hash)
		}
	}else if(action=="corrupt"){
		layers=b_field[root,"piece layers"];value=b_item[layers,1]
		if(!b_length[value])b_fail("fixture needs a layer")
		at=b_at[value];b_bytes[at]=(b_bytes[at]+1)%256
		for(at=1;at<=b_size;at++)printf "%c",b_bytes[at]
	}else{
		printf "d"
		for(i=1;i<=b_count[root];i++){
			raw(b_key[root,i]);value=b_item[root,i]
			if(value!=info){raw(value);continue}
			printf "d"
			for(j=1;j<=b_count[info];j++){
				if(b_hex(b_key[info,j])=="706965636573")continue
				raw(b_key[info,j]);raw(b_item[info,j])
			}
			printf "e"
		}
		printf "e"
	}
}
