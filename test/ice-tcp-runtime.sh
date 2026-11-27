ice_tcp_runtime() {
    mkdir "$work/runtime"
    for file in "$LIB_DIR/rtc/"*.sh "$LIB_DIR/rtc/"*.awk "$@";do
        ln -s "$file" "$work/runtime/${file##*/}"
    done
    ICE_ROOT=$work/runtime;export ICE_ROOT
}
