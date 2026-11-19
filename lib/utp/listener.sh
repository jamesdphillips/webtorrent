. "$LIB_DIR/utp/stream.sh"
. "$LIB_DIR/utp/listener-io.sh"
utp_pool_open() {
    [ "$#" -eq 1 ] || return 1
    LC_ALL=C;export LC_ALL
    utp_pool=$1
    (umask 077;mkdir "$utp_pool" && mkdir "$utp_pool/slots") || return 1
    utp_role=listen;utp_id=0;utp_first=0
    utp_have_input=0;utp_want_finish=0;utp_can_drain=0
}
utp_pool_close() {
    for utp_root in "$utp_pool"/slots/*;do
        [ -d "$utp_root" ] || continue
        utp_pool_remove
    done
}
utp_pool_poll() {
    for utp_root in "$utp_pool"/slots/*;do
        [ -d "$utp_root" ] || continue
        utp_pool_tick || utp_pool_remove
    done
}
# 1 means this is not a valid uTP packet; the caller may dispatch it elsewhere.
utp_pool_packet() {
    od -An -v -tu1 "$udp_dir/packet" | awk -f "$LIB_DIR/core/bytes.awk" -f "$LIB_DIR/utp/wire.awk" -f "$LIB_DIR/utp/route.awk" > "$utp_pool/route" || return 1
    [ -s "$utp_pool/route" ] || return 1
    IFS=' ' read -r pool_kind pool_key pool_alternate < "$utp_pool/route"
    utp_root=$utp_pool/slots/$pool_key
    if [ "$pool_kind" -eq 3 ] && [ ! -d "$utp_root" ] && [ -d "$utp_pool/slots/$pool_alternate" ];then
        utp_root=$utp_pool/slots/$pool_alternate
    fi
    if [ ! -d "$utp_root" ];then
        [ "$pool_kind" -eq 4 ] || return 0
        set -- "$utp_pool"/slots/*
        [ -d "$1" ] || set --
        [ "$#" -lt 16 ] || return 0
        mkdir "$utp_root" || return 1
        cp "$udp_dir/from" "$utp_root/to" || return 1
        cp "$utp_root/to" "$udp_dir/to" || return 1
        utp_first=$(od -An -N2 -tu2 /dev/urandom | tr -d ' ')
        : > "$utp_root/state";: > "$utp_root/bytes"
        utp_step start || return 1
        printf '%s\n' "$utp_now" > "$utp_root/started"
        od -An -v -tu1 "$udp_dir/body" > "$utp_root/bytes"
        utp_step accept || return 1
        utp_pool_actors & pool_controller=$!
        printf '%s\n' "$pool_controller" > "$utp_root/controller"
    else
        cp "$utp_root/to" "$udp_dir/to" || return 1
        od -An -v -tu1 "$udp_dir/body" > "$utp_root/bytes"
        if ! utp_step packet;then utp_pool_remove;fi
    fi
}
