# Library modules

Internal [modules](glossary.md#module) organize reusable code under `lib/`; they share the existing project quota with `src/`. A new directory creates no extra allowance.

Source and interfaces each have a separate 128 KiB limit. Interface files include headers and declaration files; unused interface allowance cannot cover source. Individual files remain capped at 4 KiB, and all authored C stays below 8 KiB. Tests and docs retain their implementation-based ratios.

Run `dash test/check-project-quotas.sh` for current totals. The checker counts files recursively, so all internal modules contribute to the same pool. `dash test/quota-categories.sh` tests independent categories and overflow.

Independently loaded extensions could receive separate quotas through an explicit future policy. Internal libraries are not extensions; no extension allowance exists now.

[Calls](library.md) · [Uses](module-dependencies.md)
