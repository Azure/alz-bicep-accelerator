metadata name = 'ALZ Bicep Accelerator - Policy Assignment Resource RBAC'
metadata description = 'Assigns resource-scoped RBAC on shared Platform monitoring resources to Landing Zones policy assignment managed identities.'

targetScope = 'subscription'

@description('Required. Landing Zones management group name.')
param parLandingZonesManagementGroupName string

@description('Required. Platform logging resource group name.')
param parMgmtLoggingResourceGroup string

@description('Required. VM Insights data collection rule name.')
param parDataCollectionRuleVMInsightsName string

@description('Required. Change Tracking data collection rule name.')
param parDataCollectionRuleChangeTrackingName string

@description('Required. Microsoft Defender for SQL data collection rule name.')
param parDataCollectionRuleMDFCSQLName string

@description('Required. Shared AMA user-assigned managed identity name.')
param parUserAssignedIdentityName string

@description('Optional. Policy assignments excluded from deployment.')
param parManagementGroupExcludedPolicyAssignments array = []

resource policyAssignmentVmChangeTracking 'Microsoft.Authorization/policyAssignments@2025-01-01' existing = if (!contains(parManagementGroupExcludedPolicyAssignments, 'Deploy-VM-ChangeTrack')) {
  name: 'Deploy-VM-ChangeTrack'
  scope: managementGroup(parLandingZonesManagementGroupName)
}

resource policyAssignmentVmMonitoring 'Microsoft.Authorization/policyAssignments@2025-01-01' existing = if (!contains(parManagementGroupExcludedPolicyAssignments, 'Deploy-VM-Monitoring')) {
  name: 'Deploy-VM-Monitoring'
  scope: managementGroup(parLandingZonesManagementGroupName)
}

resource policyAssignmentArcChangeTracking 'Microsoft.Authorization/policyAssignments@2025-01-01' existing = if (!contains(parManagementGroupExcludedPolicyAssignments, 'Deploy-vmArc-ChangeTrack')) {
  name: 'Deploy-vmArc-ChangeTrack'
  scope: managementGroup(parLandingZonesManagementGroupName)
}

resource policyAssignmentVmssChangeTracking 'Microsoft.Authorization/policyAssignments@2025-01-01' existing = if (!contains(parManagementGroupExcludedPolicyAssignments, 'Deploy-VMSS-ChangeTrack')) {
  name: 'Deploy-VMSS-ChangeTrack'
  scope: managementGroup(parLandingZonesManagementGroupName)
}

resource policyAssignmentHybridMonitoring 'Microsoft.Authorization/policyAssignments@2025-01-01' existing = if (!contains(parManagementGroupExcludedPolicyAssignments, 'Deploy-vmHybr-Monitoring')) {
  name: 'Deploy-vmHybr-Monitoring'
  scope: managementGroup(parLandingZonesManagementGroupName)
}

resource policyAssignmentVmssMonitoring 'Microsoft.Authorization/policyAssignments@2025-01-01' existing = if (!contains(parManagementGroupExcludedPolicyAssignments, 'Deploy-VMSS-Monitoring')) {
  name: 'Deploy-VMSS-Monitoring'
  scope: managementGroup(parLandingZonesManagementGroupName)
}

resource policyAssignmentMdfcDefSqlAma 'Microsoft.Authorization/policyAssignments@2025-01-01' existing = if (!contains(parManagementGroupExcludedPolicyAssignments, 'Deploy-MDFC-DefSQL-AMA')) {
  name: 'Deploy-MDFC-DefSQL-AMA'
  scope: managementGroup(parLandingZonesManagementGroupName)
}

module vmChangeTracking './modules/policy-resource-rbac.bicep' = if (!contains(parManagementGroupExcludedPolicyAssignments, 'Deploy-VM-ChangeTrack')) {
  name: 'rbac-vm-change-tracking'
  scope: resourceGroup(parMgmtLoggingResourceGroup)
  params: {
    principalId: policyAssignmentVmChangeTracking!.identity.principalId
    dataCollectionRuleName: parDataCollectionRuleChangeTrackingName
    userAssignedIdentityName: parUserAssignedIdentityName
    grantManagedIdentityOperator: true
  }
}

module vmMonitoring './modules/policy-resource-rbac.bicep' = if (!contains(parManagementGroupExcludedPolicyAssignments, 'Deploy-VM-Monitoring')) {
  name: 'rbac-vm-monitoring'
  scope: resourceGroup(parMgmtLoggingResourceGroup)
  params: {
    principalId: policyAssignmentVmMonitoring!.identity.principalId
    dataCollectionRuleName: parDataCollectionRuleVMInsightsName
    userAssignedIdentityName: parUserAssignedIdentityName
    grantManagedIdentityOperator: true
  }
}

module arcChangeTracking './modules/policy-resource-rbac.bicep' = if (!contains(parManagementGroupExcludedPolicyAssignments, 'Deploy-vmArc-ChangeTrack')) {
  name: 'rbac-arc-change-tracking'
  scope: resourceGroup(parMgmtLoggingResourceGroup)
  params: {
    principalId: policyAssignmentArcChangeTracking!.identity.principalId
    dataCollectionRuleName: parDataCollectionRuleChangeTrackingName
  }
}

module vmssChangeTracking './modules/policy-resource-rbac.bicep' = if (!contains(parManagementGroupExcludedPolicyAssignments, 'Deploy-VMSS-ChangeTrack')) {
  name: 'rbac-vmss-change-tracking'
  scope: resourceGroup(parMgmtLoggingResourceGroup)
  params: {
    principalId: policyAssignmentVmssChangeTracking!.identity.principalId
    dataCollectionRuleName: parDataCollectionRuleChangeTrackingName
    userAssignedIdentityName: parUserAssignedIdentityName
    grantManagedIdentityOperator: true
  }
}

module hybridMonitoring './modules/policy-resource-rbac.bicep' = if (!contains(parManagementGroupExcludedPolicyAssignments, 'Deploy-vmHybr-Monitoring')) {
  name: 'rbac-hybrid-monitoring'
  scope: resourceGroup(parMgmtLoggingResourceGroup)
  params: {
    principalId: policyAssignmentHybridMonitoring!.identity.principalId
    dataCollectionRuleName: parDataCollectionRuleVMInsightsName
  }
}

module vmssMonitoring './modules/policy-resource-rbac.bicep' = if (!contains(parManagementGroupExcludedPolicyAssignments, 'Deploy-VMSS-Monitoring')) {
  name: 'rbac-vmss-monitoring'
  scope: resourceGroup(parMgmtLoggingResourceGroup)
  params: {
    principalId: policyAssignmentVmssMonitoring!.identity.principalId
    dataCollectionRuleName: parDataCollectionRuleVMInsightsName
    userAssignedIdentityName: parUserAssignedIdentityName
    grantManagedIdentityOperator: true
  }
}

module mdfcDefSqlAma './modules/policy-resource-rbac.bicep' = if (!contains(parManagementGroupExcludedPolicyAssignments, 'Deploy-MDFC-DefSQL-AMA')) {
  name: 'rbac-mdfc-defsql-ama'
  scope: resourceGroup(parMgmtLoggingResourceGroup)
  params: {
    principalId: policyAssignmentMdfcDefSqlAma!.identity.principalId
    dataCollectionRuleName: parDataCollectionRuleMDFCSQLName
    userAssignedIdentityName: parUserAssignedIdentityName
    grantManagedIdentityOperator: true
  }
}
