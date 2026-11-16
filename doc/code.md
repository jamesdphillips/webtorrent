# Code rules

Read these original rules:

- [Standards](../.og/doc/contrib/standards.md)
- [Shell language and consent](../.og/doc/contrib/posix-sh.md)
- [Shell file names and modes](../.og/doc/contrib/script-files.md)
- [Standard streams](../.og/doc/contrib/the-stdio-imperative.md)
- [Thin commands](../.og/doc/contrib/thin-commands.md)
- [Prove the example first](../.og/doc/contrib/prototype-first.md)
- [File organization](../.og/doc/contrib/file-organization.md)
- [Rebalance and compact](../.og/doc/contrib/proc-repack.md)
- [Save source material](../.og/doc/contrib/reference-files.md)

See the [project layout](layout.md) and [checks](checks.md).

Transport constraints: keep all authored `.c` files together below 8192 bytes and compile them only with `../shcc-cli/bin/cc`. C is for OS calls; protocol logic belongs in shell/awk. Reuse OS facilities and measure the full cost. Ask before any install; no large engine by default.
