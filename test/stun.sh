. "$(dirname "$0")/stun-fixture.sh"
for id in 1 2 3; do
    sed -n "${id}p" "$work/vectors" >"$work/vector"
    awk -v work="$work" -f lib/core/bytes.awk -f lib/ice/stun.awk -f test/stun.awk \
        "$work/vector" >"$work/input.$id"
    /usr/bin/openssl dgst -sha1 -hmac 'VOkJxbRl1RmTxUk/WvJxBt' -binary \
        <"$work/input.$id" >"$work/mac"
    cmp "$work/expected.$id" "$work/mac"
    /usr/bin/openssl dgst -sha1 -hmac wrong-password -binary \
        <"$work/input.$id" >"$work/mac"
    if cmp -s "$work/expected.$id" "$work/mac"; then exit 1; fi
    /usr/bin/openssl dgst -sha1 -hmac 'VOkJxbRl1RmTxUk/WvJxBt' -binary \
        <"$work/unadjusted.$id" >"$work/mac"
    if cmp -s "$work/expected.$id" "$work/mac"; then exit 1; fi
done
printf 'PASS: RFC STUN requests, IPv4/IPv6 addresses, CRC, HMAC input, and rejection\n'
