. "$LIB_DIR/native/cache-key.sh"
native_cache_open() {
    native_target=$1
    native_cache_root=${XDG_CACHE_HOME:-$HOME/Library/Caches}/webtorrent-cli/native
    case $native_cache_root in /*) ;; *) printf 'webtorrent: cache path must be absolute\n' >&2;return 1 ;; esac
    (umask 077;mkdir -p "$native_cache_root") || return 1
    native_key=$(native_source_key) || return 1
    native_compiler=$(native_compiler_key) || return 1
    native_index=$native_cache_root/$native_target-$native_key
}
native_cache_hit() {
    native_name=$(readlink "$native_index") || return 1
    case $native_name in "$native_target-$native_key-"*) ;; *) return 1 ;; esac
    native_identity=${native_name#"$native_target-$native_key-"}
    case $native_identity in *[!0-9a-f-]*) return 1 ;; esac
    native_built=${native_identity%-*};native_hash=${native_identity##*-}
    case $native_built$native_hash in *[!0-9a-f]*) return 1 ;; esac
    [ "${#native_built}:${#native_hash}" = 64:64 ] || return 1
    [ -z "$native_compiler" ] || [ "$native_compiler" = "$native_built" ] || return 1
    native_cached=$native_cache_root/$native_name
    [ -f "$native_cached" ] && [ ! -L "$native_cached" ] && [ -x "$native_cached" ] || return 1
    [ "$(native_digest "$native_cached")" = "$native_hash" ]
}
native_cache_publish() {
    [ -n "$native_compiler" ] || { printf 'webtorrent: initial native build needs the sibling shcc compiler\n' >&2;return 1; }
    [ "$(native_source_key)" = "$native_key" ] && [ "$(native_compiler_key)" = "$native_compiler" ] || {
        printf 'webtorrent: native build inputs changed; retry\n' >&2;return 1;
    }
    stage=$(mktemp -d "$native_cache_root/.publish.XXXXXXXX") || return 1
    cp "$1" "$stage/program" && chmod 555 "$stage/program" || return 1
    native_hash=$(native_digest "$stage/program") || return 1
    native_cached=$native_cache_root/$native_target-$native_key-$native_compiler-$native_hash
    if ! ln "$stage/program" "$native_cached" 2>/dev/null;then
        [ ! -d "$native_cached" ] || return 1
        if [ -L "$native_cached" ] || [ ! -x "$native_cached" ] || [ "$(native_digest "$native_cached")" != "$native_hash" ];then
            mv -f "$stage/program" "$native_cached" || return 1
        fi
    fi
    [ ! -d "$native_index" ] || return 1
    ln -s "${native_cached##*/}" "$stage/index" && mv -f "$stage/index" "$native_index"
}
native_cache_copy() {
    [ ! -x "$output" ] || ! cmp -s "$native_cached" "$output" || return 0
    native_output_stage=$(mktemp "${output%/*}/.webtorrent-native.XXXXXXXX") || return 1
    native_mask=$(umask)
    native_mode=$(printf '%03o' "$((0777 & ~native_mask))") || return 1
    cp "$native_cached" "$native_output_stage" && chmod "$native_mode" "$native_output_stage" && mv -f "$native_output_stage" "$output"
}
