# Checks

Run from the repo root:

```sh
dash test/contrib.sh
dash test/check-project-quotas.sh
dash test/swarm.sh
```

The transfer test needs aria2, BSD netcat (`nc -k -l`), OpenSSL, and local sockets. It runs the CLI with dash and checks files, URLs, magnets, bytes, errors, and temp cleanup. No Python is used.

The [fixtures](../glossary.md#fixture) follow the saved [BitTorrent specs](../ref/SOURCES). Test ports are chosen from the process ID; a port in use will fail the test. Each command has a 30-second limit.

The rule check covers file modes, shell syntax, layout, local doc links, and saved source hashes. Size checks bound files and totals. They bound `bin/` by `src/` to keep wrappers small; app code need not be smaller than shared code.

Review meaning and [POSIX](../glossary.md#posix-shell) use too. These checks cannot prove every writing or design rule.
