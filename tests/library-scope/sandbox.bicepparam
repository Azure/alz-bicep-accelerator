using '../../templates/core/governance/mgmt-groups/sandbox/main.bicep'

param parEnableTelemetry = false
param sandboxConfig = {
  createOrUpdateManagementGroup: true
  managementGroupName: 'sandbox'
  managementGroupParentId: 'contoso'
  managementGroupIntermediateRootName: 'contoso'
  managementGroupLibraryRootName: 'isv_alz'
}