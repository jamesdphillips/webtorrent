# Build profiles

`data/profiles/{bare,default,full}` select [modules](glossary.md#module). `data/modules` lists dependencies and the required CLI core. Custom lists need both. Added modules are copied; registration does not add workflow hooks.

`script/package-profile PROFILE OUTPUT.tar` is an internal publisher. It copies selected code, checks budgets, builds [native prebuilts](native-prebuilt.md) and publishes atomically without replacing existing outputs.

Source and interfaces each stay within 584 KiB; default source within 512 KiB. Files stay within 4 KiB; C below 8 KiB. Publisher code counts toward source.

Packaged [WebRTC](glossary.md#webrtc) on `152411f` passes both shells: two40000-byte downloads,80000 uploaded and concurrent workers. No consumer SDK/compiler/cache. [Proof and limits](../ref/os-transport/packaged-rtc-current-proof.json) · [Repeat](../test/profiles-rtc.sh). Full suite pending.

[Other checks](../test/profiles.sh) · [Use](../man/profiles.md) · [ICE servers](../man/ice.md).
