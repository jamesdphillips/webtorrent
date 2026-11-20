merkle_leaves() ( merkle_launch 0 0 leaves; )
v2_hash() ( [ "$#" -eq 1 ] && merkle_launch 0 "$1" data; )
