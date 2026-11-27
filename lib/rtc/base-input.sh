base_input_open() {
    in=0;stun=0
    if [ "${BASE_CONTROL_PRIORITY-no}" = yes ];then
        mkdir "$base/stun"
        printf '0\n' >"$base/stun-in"
    fi
}
base_input_queue() {
    base_input_lane
    if [ ! -f "$base/$input_lane/$input_index" ];then
        cp "$udp_dir/packet" "$base/$input_lane/.next"&&mv "$base/$input_lane/.next" "$base/$input_lane/$input_index"||return 1
        case $input_lane in stun) stun=$(((stun+1)%32));;in) in=$(((in+1)%32));;esac
    elif [ -f "$base/../../capture" ];then
        dropped=$((dropped+1));printf '%s %s\n' "$dropped" "$udp_received" >"$base/capture/dropped"||return 1
    fi
}
base_input_lane() {
    input_lane=in;input_index=$in
    case ${BASE_CONTROL_PRIORITY-no}:$((first)) in yes:0|yes:1) input_lane=stun;input_index=$stun;;esac
}
