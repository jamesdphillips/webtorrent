function v2_info(    n,i,key){
	n=piece_length;vbase=0
	while(n>16384 && n%2==0){n/=2;vbase++}
	if(n!=16384)b_fail("invalid v2 piece length")
	n=b_field[root,"piece layers"]
	if(b_type[n]!="d")b_fail("missing piece layers")
	for(i=1;i<=b_count[n];i++)vlayers[b_hex(b_key[n,i])]=b_item[n,i]
	printf "%s","" > (plan_dir "/v2-layers")
	if(fetch_layers=="yes")printf "%s","" > (plan_dir "/v2-requests")
	v2_tree(b_field[info,"file tree"],"",1)
	for(key in vlayers)if(!vused[key])b_fail("unknown piece layer")
	if(!num_files)b_fail("no files")
	print vbase > (plan_dir "/v2")
}
function v2_tree(node,path,depth,    i,key,value,size,hash,layer,n,j,height,width){
	if(b_type[node]!="d" || !b_count[node])b_fail("invalid file tree")
	for(i=1;i<=b_count[node];i++){
		key=b_key[node,i];value=b_item[node,i]
		if(b_length[key]){vparts[depth]=key;v2_tree(value,path (path!="" ? "," : "") b_quote(key),depth+1)}
		else{
			if(path=="" || b_count[node]!=1 || b_type[value]!="d")b_fail("invalid file tree leaf")
			size=b_uint(b_field[value,"length"]);n=b_field[value,"pieces root"];hash=b_hex(n)
			if(size ? b_type[n]!="s" || b_length[n]!=32 || hash~/^0+$/ : n)b_fail("invalid pieces root")
			n=int(size/piece_length)+(size%piece_length!=0)
			if(size>piece_length){
				if(fetch_layers=="yes"){
					if(!vused[hash]++){
						vbudget+=n*32;if(vbudget>16777216)b_fail("piece layers exceed metadata budget")
						height=vbase;width=1
						while(width<n){width*=2;height++}
						printf "%s %d %d %.0f\n",hash,vbase,height,n > (plan_dir "/v2-requests")
						layer=b_field[value,"pieces root"]
						for(j=0;j<32;j++)printf "%c",b_bytes[b_at[layer]+j] > (plan_dir "/root-" hash)
						close(plan_dir "/root-" hash)
					}
				}else{
				layer=vlayers[hash]
				if(!layer || b_length[layer]!=n*32)b_fail("invalid piece layer size")
				if(!vused[hash]++){
					print hash > (plan_dir "/v2-layers")
					for(j=0;j<b_length[layer];j++)printf "%c",b_bytes[b_at[layer]+j] > (plan_dir "/layer-" hash)
					close(plan_dir "/layer-" hash)
				}
				}
			}
			vfiles[++vfile_count]=value;vdepth[vfile_count]=depth-1
			for(j=1;j<depth;j++)vpaths[vfile_count,j]=vparts[j]
			info_add(size,"[" path "]","");num_pieces+=n
		}
	}
}
function v2_prepare(    tree,skip,i,j,path){
	tree=b_field[info,"file tree"];skip=0
	files_node=++b_nodes;b_type[files_node]="l";b_count[files_node]=num_files
	if(b_count[tree]==1){
		name=b_key[tree,1]
		if(b_field[b_item[tree,1],""])files_node=0
		else skip=1
	}
	if(files_node)for(i=1;i<=num_files;i++){
		path=++b_nodes;b_type[path]="l";b_count[path]=vdepth[i]-skip
		for(j=skip+1;j<=vdepth[i];j++)b_item[path,j-skip]=vpaths[i,j]
		b_field[vfiles[i],"path"]=path;b_item[files_node,i]=vfiles[i]
	}
}
function v2_map(    i,size,height,blocks,width,hash,layer,j,take,offset,file_height){
	printf "%s","" > (plan_dir "/map")
	printf "%s","" > (plan_dir "/v2-files")
	for(i=1;i<=num_files;i++){
		size=b_uint(b_field[vfiles[i],"length"])
		hash=b_hex(b_field[vfiles[i],"pieces root"]);layer=b_hex(vlayers[hash]);height=vbase
		blocks=int(size/16384)+(size%16384!=0);width=1;file_height=0
		while(width<blocks){width*=2;file_height++}
		if(size)printf "%s %.0f %.0f %d\n",hash,offset,size,file_height > (plan_dir "/v2-files")
		if(size<=piece_length)height=file_height
		for(j=0;size;j++){
			take=(size>piece_length?piece_length:size)
			print (layer!=""?substr(layer,j*64+1,64):hash) > (plan_dir "/hashes")
			printf "%.0f %.0f %d\n",offset,take,height > (plan_dir "/map")
			offset+=take;size-=take
		}
	}
}
