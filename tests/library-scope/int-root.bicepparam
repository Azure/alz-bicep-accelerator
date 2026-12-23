using '../../templates/core/governance/mgmt-groups/int-root/main.bicep'

param parEnableTelemetry = false
param intRootConfig = {
  createOrUpdateManagementGroup: true
  managementGroupName: 'contoso'
  managementGroupLibraryRootName: 'isv_alz'
}