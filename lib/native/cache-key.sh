native_digest() {
    native_sum=$(shasum -a 256 "$1") || return 1
    printf '%s\n' "${native_sum%% *}"
}
native_source_key() (
    cd "$LIB_DIR/native" || exit 1
    find -L . -type f ! -name .DS_Store -print0 > "$work/native-files" || exit 1
    xargs -0 shasum -a 256 < "$work/native-files" > "$work/native-sums" || exit 1
    LC_ALL=C sort "$work/native-sums" > "$work/native-key" || exit 1
    uname -sm >> "$work/native-key" || exit 1
    sw_vers -buildVersion >> "$work/native-key" || exit 1
    xcrun --show-sdk-path >> "$work/native-key" || exit 1
    xcrun --show-sdk-version >> "$work/native-key" || exit 1
    native_digest "$work/native-key"
)
native_compiler_key() (
    cd "$LIB_DIR/../../shcc-cli" 2>/dev/null || exit 0
    [ -x bin/cc ] || exit 0
    find -L bin src lib include -type f ! -name .DS_Store ! -name AGENTS.md -print0 > "$work/compiler-files" || exit 1
    xargs -0 shasum -a 256 < "$work/compiler-files" > "$work/compiler-sums" || exit 1
    LC_ALL=C sort "$work/compiler-sums" > "$work/compiler-key" || exit 1
    native_digest "$work/compiler-key"
)
