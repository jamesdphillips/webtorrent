function v2_info(    n,i,key){
	n=piece_length;vbase=0
	while(n>16384 && n%2==0){n/=2;vbase++}
	if(n!=16384)b_fail("invalid v2 piece length")
	n=b_field[root,"piece layers"]
	if(b_type[n]!="d")b_fail("missing piece layers")
	for(i=1;i<=b_count[n];i++)vlayers[b_hex(b_key[n,i])]=b_item[n,i]
	printf "%s","" > (plan_dir "/v2-layers")
	v2_tree(b_field[info,"file tree"],"")
	for(key in vlayers)if(!vused[key])b_fail("unknown piece layer")
	if(!num_files)b_fail("no files")
	print vbase > (plan_dir "/v2")
}
function v2_tree(node,path,    i,key,value,size,hash,layer,n,j){
	if(b_type[node]!="d" || !b_count[node])b_fail("invalid file tree")
	for(i=1;i<=b_count[node];i++){
		key=b_key[node,i];value=b_item[node,i]
		if(b_length[key])v2_tree(value,path (path!="" ? "," : "") b_quote(key))
		else{
			if(path=="" || b_count[node]!=1 || b_type[value]!="d")b_fail("invalid file tree leaf")
			size=b_uint(b_field[value,"length"]);n=b_field[value,"pieces root"];hash=b_hex(n)
			if(size ? b_type[n]!="s" || b_length[n]!=32 || hash~/^0+$/ : n)b_fail("invalid pieces root")
			n=int(size/piece_length)+(size%piece_length!=0)
			if(size>piece_length){
				layer=vlayers[hash]
				if(!layer || b_length[layer]!=n*32)b_fail("invalid piece layer size")
				if(!vused[hash]++){
					print hash > (plan_dir "/v2-layers")
					for(j=0;j<b_length[layer];j++)printf "%c",b_bytes[b_at[layer]+j] > (plan_dir "/layer-" hash)
					close(plan_dir "/layer-" hash)
				}
			}
			info_add(size,"[" path "]","");num_pieces+=n
		}
	}
}
