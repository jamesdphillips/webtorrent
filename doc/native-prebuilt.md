# Native prebuilts

[Native](dependencies.md) helpers live at `data/native/{datagram,transport}`. Each has a `.meta` file with one line: native source [SHA-256](glossary.md#sha-256), minimum macOS version, OS name, architecture and binary SHA-256. The source key hashes the native module without local SDK details.

Builders try a bundle before SDK discovery or the [build cache](native-cache.md). A valid bundle works without shcc or an SDK. It must match the native sources and host platform; the host must meet its minimum OS version. Use the publisher’s macOS version, which shcc uses as its deployment target.

Damaged or incompatible bundles rebuild when shcc exists; otherwise they fail with a reinstall hint. Hashes check package contents; publisher trust stays separate. Outputs retain the cache builder’s atomic copy rules.

[Checks](../test/native-prebuilt.sh) use real native helpers and mutual DTLS, with no consumer compiler and SDK discovery disabled. Use [profiles](profiles.md) for packaging.
