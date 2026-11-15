- POSIX-compatible shell script only; I'll make an exception for tests. Maybe.

# Quotas

- No source code file may exceed 4096 bytes.
- Combined src/ and lib/ ("source code") size must not exceed 64 KiB (65536 bytes).
- src/ size must not exceed lib/ size.
- test/ size must not exceed 4 times the combined src/ and lib/ size.
- AGENTS.md files are excluded from other size caps; collectively they must not exceed 8 KiB (8192 bytes).
- check-project-quotas.sh is exempt from all size caps.
- Each doc/ document must not exceed 8 KiB; doc/ must not exceed twice the combined src/ and lib/ size.
- Each man/ document must not exceed 8 KiB; man/ must not exceed the combined src/ and lib/ size.
- data/ must not exceed 16 times the source code quota (1 MiB).
