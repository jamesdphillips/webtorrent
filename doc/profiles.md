# Build profiles

`data/profiles/{bare,default,full}` select [modules](glossary.md#module). `data/modules` lists dependencies and the required CLI core. Custom lists need both. Added modules are copied; registration does not add workflow hooks.

`script/package-profile PROFILE OUTPUT.tar` is an internal publisher. It copies selected bindings/libraries, checks budgets, builds matching [native prebuilts](native-prebuilt.md) and publishes atomically, preserving existing outputs.

Source and interfaces each stay within 584 KiB; default source within 512 KiB. Files stay within 4 KiB; C below 8 KiB. Publisher code counts toward source.

Packaged [WebRTC](glossary.md#webrtc) checks on `db663aa` pass in both shells: two verified downloads of 40000 bytes, 80000 uploaded bytes, overlapping workers, stopped then Close 1000. Consumers have no SDK, compiler or cache. [Repeat](../test/profiles-rtc.sh). Full suite pending.

[Other checks](../test/profiles.sh) · [Use](../man/profiles.md) · [ICE servers](../man/ice.md).
