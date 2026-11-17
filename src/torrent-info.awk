function file_path(node,    i,part) {
    if (b_type[node]!="l" || !b_count[node]) b_fail("empty or invalid file path")
    for (i=1; i<=b_count[node]; i++) {
        part=b_item[node,i]
        if (b_type[part]!="s" || !b_length[part]) b_fail("invalid path component")
    }
    return b_json(node)
}
END {
    root=b_parse(0)
    if (b_pos!=b_size+1 || b_type[root]!="d") b_fail("expected one dictionary")
    info=b_field[root,"info"]
    if (b_type[info]!="d") b_fail("missing info dictionary")
    name=b_field[info,"name"]
    if (b_type[name]!="s" || !b_length[name]) b_fail("missing name")
    name_json=b_quote(name)
    piece_length=b_uint(b_field[info,"piece length"])
    if (!piece_length) b_fail("zero piece length")
    pieces=b_field[info,"pieces"]
    if (b_type[pieces]!="s" || b_length[pieces]%20) b_fail("expected v1 piece hashes")
    files_node=b_field[info,"files"]; length_node=b_field[info,"length"]
    if ((!files_node)==(!length_node)) b_fail("expected files or length, not both")
    files="["; total=0
    if (files_node) {
        if (b_type[files_node]!="l" || !b_count[files_node]) b_fail("invalid file list")
        num_files=b_count[files_node]
        for (i=1; i<=num_files; i++) {
            file=b_item[files_node,i]
            if (b_type[file]!="d") b_fail("invalid file entry")
            file_size=b_uint(b_field[file,"length"])
            if (total>9007199254740991-file_size) b_fail("total length exceeds exact range")
            total+=file_size
            path=file_path(b_field[file,"path"])
            files=files (i>1 ? "," : "") "{\"Length\":" sprintf("%.0f",file_size) ",\"Path\":" path
            if (b_field[file,"path.utf-8"])
                files=files ",\"PathUtf8\":" file_path(b_field[file,"path.utf-8"])
            files=files "}"
        }
    } else {
        total=b_uint(length_node); num_files=1
        files=files "{\"Length\":" sprintf("%.0f",total) ",\"Path\":[" name_json "]}"
    }
    files=files "]"
    num_pieces=b_length[pieces]/20
    if (num_pieces!=int(total/piece_length)+(total%piece_length!=0))
        b_fail("piece count does not match file lengths")
    result="\"Name\":" name_json ",\"Name.Utf8\":" (b_field[info,"name.utf-8"] ? b_quote(b_field[info,"name.utf-8"]) : "\"\"")
    result=result ",\"PieceLength\":" sprintf("%.0f",piece_length) ",\"NumPieces\":" num_pieces
    result=result ",\"NumFiles\":" num_files ",\"TotalLength\":" sprintf("%.0f",total)
    result=result ",\"Announce\":" (b_field[root,"announce"] ? b_quote(b_field[root,"announce"]) : "\"\"")
    result=result ",\"AnnounceList\":" b_json(b_field[root,"announce-list"])
    result=result ",\"UrlList\":" b_json(b_field[root,"url-list"])
    if (b_field[root,"nodes"]) result=result ",\"Nodes\":" b_json(b_field[root,"nodes"])
    result=result ",\"Files\":" files "}"
    for (i=b_start[info]; i<=b_end[info]; i++) printf "%c",b_bytes[i] > info_file
    close(info_file)
    if (download=="yes") download_plan()
    print result
}
