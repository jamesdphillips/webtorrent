LIB_DIR=$SRC_DIR/../lib
. "$LIB_DIR/profile/package.sh"
[ "$#" = 2 ]||{ printf 'Usage: script/package-profile PROFILE OUTPUT.tar\n' >&2;exit 1; }
profile_make "$@"
