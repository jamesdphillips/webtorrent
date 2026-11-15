Use standard streams

Prefer [stdin and stdout](../glossary.md#standard-streams) when a command transforms data. Let callers choose the files and compose the steps.

For example: `compile-wat < input.wat > output.wasm`.

Reading input as it arrives rather than buffering it all is a separate design choice. Choose it when input size or latency calls for it.

See [POSIX redirection](https://pubs.opengroup.org/onlinepubs/9799919799/utilities/V3_chap02.html#tag_19_07) and [pipelines](https://pubs.opengroup.org/onlinepubs/9799919799/utilities/V3_chap02.html#tag_19_09_02) for shell composition.

[Source backups and provenance](../../ref/SOURCES).
