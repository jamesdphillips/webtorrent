# Packaged WebRTC check

`KEEP_WORK=yes dash test/profiles-rtc.sh` makes a fresh full-profile archive and runs [WebRTC](glossary.md#webrtc) transfers in both shells. The [helper](../test/profiles/rtc.sh) accepts an archive and fixture-project path.

Each consumer uses archived bindings, libraries and native helpers, attaching test files and a loopback-only local gather function. Two downloads match 40000 bytes each; uploads total 80000, workers overlap and the tracker completes. Consumer compiler, [SDK](dependencies.md) and cache paths stay unavailable.

This gather seam is separate from independent Safari, [NAT](glossary.md#nat) and [TURN](glossary.md#turn) proof. [Remaining checks](rtc-work.md).

Evidence pins archive, publisher, fixture, helper and consumer inputs before/after. The fixture retires its actors; wrappers stop owned child processes. Success removes temporary files unless KEEP_WORK=yes; failure retains logs and fixture roots. [Profiles](profiles.md).
