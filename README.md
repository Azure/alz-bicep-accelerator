# Bicep Azure Verified Modules for Platform Landing Zone (ALZ)

[![license](https://img.shields.io/badge/License-MIT-purple.svg)](LICENSE)
[![OpenSSF Scorecard](https://api.scorecard.dev/projects/github.com/Azure/alz-bicep-accelerator/badge)](https://scorecard.dev/viewer/?uri=github.com/Azure/alz-bicep-accelerator)
![GitHub release (latest SemVer)](https://img.shields.io/github/v/release/Azure/alz-bicep-accelerator?style=flat&logo=github)
![GitHub closed pull requests](https://img.shields.io/github/issues-pr-closed/Azure/alz-bicep-accelerator)
![GitHub contributors](https://img.shields.io/github/contributors/Azure/alz-bicep-accelerator)

## Introduction

This repository provides the starter modules for the Azure Landing Zones IaC Bicep Accelerator.

Please head over to [aka.ms/alz/acc](https://aka.ms/alz/acc) for detailed features and usage instructions.

## Custom Governance Libraries

Use ALZ Library archetype overrides and an architecture definition to select
policy assets without editing generated JSON files. Keep those source files in
your own library and configure its dependency in
`templates/core/governance/tooling/alz_library_metadata.json`.

When generating Bicep assets, use an architecture name that matches the root
management group ID in that architecture. The current `alzlibtool`
`--for-alz-bicep` transformation uses the architecture name to find custom policy
definition scopes and emit `{customPolicyDefinitionScopeId}` placeholders in
policy set definitions. Changing only the output folder name does not change
that matching behavior. This is a generator constraint, not a requirement that
the deployed intermediate root use the same name.

For example, from `templates/core/governance/tooling`, with a custom architecture
and its root management group both named `isv_alz`:

```powershell
alzlibtool generate architecture . isv_alz --for-alz-bicep -o ../lib
./Update-AlzLibraryReferences.ps1 -AlzLibraryRoot ../lib/isv_alz -WhatIf
```

Review the preview, then rerun the references script without `-WhatIf`. Verify
that custom policy references inside generated initiatives contain the expected
placeholder and that Bicep references point to the intended generated library.
Do not manually replace policy IDs throughout the generated JSON as an upgrade
strategy. See the [generator implementation](https://github.com/Azure/alzlib/blob/main/cmd/alzlibtool/command/generate/architecture.go)
and [ALZ Library archetype override guidance](https://azure.github.io/Azure-Landing-Zones-Library/assets/archetype-overrides/).

Set `managementGroupLibraryRootName` in each management group's configuration
to the source root used in the generated policy assignment IDs. It defaults to
`alz`, so existing deployments using the standard library need no change. Keep
the deployment's intermediate-root name separate. For example, an int-root
configuration targeting `contoso` can include:

```bicep
param intRootConfig = {
	createOrUpdateManagementGroup: true
	managementGroupName: 'contoso'
	managementGroupLibraryRootName: 'isv_alz'
}
```

In child configurations, set `managementGroupLibraryRootName: 'isv_alz'` and
`managementGroupIntermediateRootName: 'contoso'`, and retain the correct child
name and parent for your hierarchy. Both policy assignment override paths use
the configured source scope. Built-in policy IDs are not rewritten.

Archetype overrides do not generate or remove Bicep management-group templates
or deployment pipeline stages. Align those separately with the custom
architecture. Before deployment, run `./tests/Validate-LibraryScope.ps1`, compile
the parameter files, and review the complete deployment What-If, including
policy removals and any deployment-stack cleanup. Compilation and local wiring
checks do not establish deployment acceptance.

## Contributing

This project welcomes contributions and suggestions.  Most contributions require you to agree to a
Contributor License Agreement (CLA) declaring that you have the right to, and actually do, grant us
the rights to use your contribution. For details, visit [https://cla.opensource.microsoft.com](https://cla.opensource.microsoft.com).

When you submit a pull request, a CLA bot will automatically determine whether you need to provide
a CLA and decorate the PR appropriately (e.g., status check, comment). Simply follow the instructions
provided by the bot. You will only need to do this once across all repos using our CLA.

This project has adopted the [Microsoft Open Source Code of Conduct](https://opensource.microsoft.com/codeofconduct/).
For more information see the [Code of Conduct FAQ](https://opensource.microsoft.com/codeofconduct/faq/) or
contact [opencode@microsoft.com](mailto:opencode@microsoft.com) with any additional questions or comments.

## Trademarks

This project may contain trademarks or logos for projects, products, or services. Authorized use of Microsoft
trademarks or logos is subject to and must follow
[Microsoft's Trademark & Brand Guidelines](https://www.microsoft.com/legal/intellectualproperty/trademarks/usage/general).
Use of Microsoft trademarks or logos in modified versions of this project must not cause confusion or imply Microsoft sponsorship.
Any use of third-party trademarks or logos are subject to those third-party's policies.
