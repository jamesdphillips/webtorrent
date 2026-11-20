function file_path(node,    i,part) {
	if (b_type[node]!="l" || !b_count[node]) b_fail("empty or invalid file path")
	for (i=1; i<=b_count[node]; i++) {
		part=b_item[node,i]
		if (!b_length[part]) b_fail("invalid path component")
	}
	return b_json(node)
}
function info_add(size,path,utf8){
	if(total>9007199254740991-size)b_fail("total length exceeds exact range")
	total+=size
	files=files (num_files++ ? "," : "") "{\"Length\":" sprintf("%.0f",size) ",\"Path\":" path (utf8!="" ? ",\"PathUtf8\":" utf8 : "") "}"
}
END {
	root=b_parse(0)
	if (b_pos!=b_size+1 || b_type[root]!="d") b_fail("expected one dictionary")
	info=b_field[root,"info"]
	if (b_type[info]!="d") b_fail("missing info dictionary")
	meta=b_field[info,"meta version"]
	if(meta && b_uint(meta)!=2)b_fail("unsupported meta version")
	print (b_type[b_field[info,"private"]]=="i" && b_value[b_field[info,"private"]]==1 ? 1 : 0) > (plan_dir "/private")
	name=b_field[info,"name"]
	if (b_type[name]!="s" || !b_length[name]) b_fail("missing name")
	name_json=b_quote(name)
	piece_length=b_uint(b_field[info,"piece length"])
	if (!piece_length) b_fail("zero piece length")
	pieces=b_field[info,"pieces"]
	files="[";total=num_files=num_pieces=0
	if(version2=="yes" && !meta)b_fail("missing v2 meta version")
	if(meta && (!pieces || version2=="yes")){
		pieces=0
		v2=1
		v2_info()
		if(download=="yes")v2_prepare()
	}else{
		if (b_type[pieces]!="s" || b_length[pieces]%20) b_fail("expected v1 piece hashes")
		files_node=b_field[info,"files"]; length_node=b_field[info,"length"]
		if ((!files_node)==(!length_node)) b_fail("expected files or length, not both")
		if (files_node) {
			if (b_type[files_node]!="l" || !b_count[files_node]) b_fail("invalid file list")
			for (i=1; i<=b_count[files_node]; i++) {
				file=b_item[files_node,i]
				if (b_type[file]!="d") b_fail("invalid file entry")
				info_add(b_uint(b_field[file,"length"]),file_path(b_field[file,"path"]),b_field[file,"path.utf-8"] ? file_path(b_field[file,"path.utf-8"]) : "")
			}
		} else {
			info_add(b_uint(length_node),"[" name_json "]","")
		}
		num_pieces=b_length[pieces]/20
		if (num_pieces!=int(total/piece_length)+(total%piece_length!=0))
			b_fail("piece count does not match file lengths")
	}
	files=files "]"
	nodes=(b_field[root,"nodes"] ? ",\"Nodes\":" b_json(b_field[root,"nodes"]) : "")
	for (i=b_start[info]; i<=b_end[info]; i++) printf "%c",b_bytes[i] > info_file
	close(info_file)
	if (download=="yes") {download_plan();if(v2)v2_map()}
	printf "\"Name\":%s,\"Name.Utf8\":%s,\"PieceLength\":%.0f,\"NumPieces\":%.0f,\"NumFiles\":%.0f,\"TotalLength\":%.0f,\"Announce\":%s,\"AnnounceList\":%s,\"UrlList\":%s",name_json,(b_field[info,"name.utf-8"] ? b_quote(b_field[info,"name.utf-8"]) : "\"\""),piece_length,num_pieces,num_files,total,(b_field[root,"announce"] ? b_quote(b_field[root,"announce"]) : "\"\""),b_json(b_field[root,"announce-list"]),b_json(b_field[root,"url-list"])
	print nodes ",\"Files\":" files "}"
}
