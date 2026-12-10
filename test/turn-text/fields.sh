# Positive realm scalars include multibyte text; byte length alone is insufficient.
for value in 7265616c6d 7265616c6d2dc3a9;do packet "$value" 6e31;fields;grep '^REALM ' "$turn_dir/fields" >/dev/null;done
repeat "$work/realm-hex" 127 c3a9
packet "$(cat "$work/realm-hex")" 6e31;fields
repeat "$work/realm-hex" 128 c3a9
long_realm=$(cat "$work/realm-hex")
for value in 80 c0af eda080 f4908080 00 0a 7f c285 "$long_realm";do
 packet "$value" 6e31
 if fields;then exit 1;fi
 [ ! -s "$turn_dir/fields" ]
done
repeat "$work/realm-hex" 128 61
packet "$(cat "$work/realm-hex")" 6e31
if fields;then exit 1;fi
[ ! -s "$turn_dir/fields" ]
# Legacy USERNAME parsing remains compatible through763 valid UTF8 octets.
repeat "$work/user-hex" 763 75
packet 7265616c6d 6e31 "$(cat "$work/user-hex")";fields
packet 7265616c6d 6e31 80
if fields;then exit 1;fi
[ ! -s "$turn_dir/fields" ]
