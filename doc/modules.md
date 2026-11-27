# Library modules

Internal [modules](glossary.md#module) organize reusable code under `lib/`; they share the existing project quota with `src/`. A new directory creates no extra allowance.

Source and interfaces each have a separate 576 KiB limit. Interface files include headers and declaration files; unused interface allowance cannot cover source. Individual files remain capped at 4 KiB, and all authored C stays below 8 KiB. Tests and docs retain their implementation-based ratios.

Run `dash test/check-project-quotas.sh` for current totals. The checker counts files recursively, so all internal modules contribute to the same pool. `dash test/quota-categories.sh` tests independent categories and overflow.

Independently loaded [extensions](extensions.md) each receive 256 KiB for source and a separate 256 KiB for interfaces. Internal library directories remain in the shared pool.

[Calls](library.md) · [Uses](module-dependencies.md)
