# Build profiles

`data/profiles/{bare,default,full}` list one [module](glossary.md#module) per line. `data/modules` records each module and its dependencies; its `required` row defines the CLI core. A custom list must include that core and their dependencies. Register added modules there; selection copies files without adding workflow hooks.

`script/package-profile PROFILE OUTPUT.tar` is an internal publisher binding. PROFILE can be a preset or a list path. It copies runtime bindings and libraries, checks their budgets, builds matching [native prebuilts](native-prebuilt.md), then publishes a new archive atomically. Existing outputs stay intact.

Selected source and interfaces each stay within 576 KiB; default source stays within 512 KiB. Files stay within 4 KiB; C stays below 8 KiB. Publisher code counts toward the shared source budget.

[Checks](../test/profiles.sh) cover both shells, relocation, SDK-free consumers, dependency/quota rejection and publication failures. [Use](../man/profiles.md).
