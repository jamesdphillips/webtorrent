# Extension quotas

An extension is an independently loaded add-on, optional to the built-in library workflows. Each owns `extensions/NAME/` and receives 256 KiB for source plus a separate 256 KiB for interfaces. Files retain the 4 KiB limit. Extensions also count toward the existing global C ceiling below 8 KiB.

Internal `lib/` directories stay in the shared 584 KiB pool. Moving a built-in library to an extension directory does not make it an extension. Standalone helper commands and BitTorrent protocol extensions such as `ut_metadata` are built-in code, not add-on packages.

Current imports contain no independently loaded add-ons, so nothing was reclassified. This policy adds no loader or package dependency.

`dash test/extension-quotas.sh` checks independent extension limits, shared-core overflow, category separation, file limits, and unowned files. Test/doc ratios use actual implementation bytes, including extension source; header allowance cannot inflate them. [Shared quota](modules.md).
