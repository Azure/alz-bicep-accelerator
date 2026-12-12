targetScope = 'resourceGroup'

@description('Required. Policy assignment managed identity principal ID.')
param principalId string

@description('Required. Name of the Data Collection Rule.')
param dataCollectionRuleName string

@description('Optional. Name of the shared AMA user-assigned managed identity.')
param userAssignedIdentityName string = ''

@description('Optional. Grant Monitoring Contributor on the DCR.')
param grantMonitoringContributor bool = true

@description('Optional. Grant Log Analytics Contributor on the DCR.')
param grantLogAnalyticsContributor bool = true

@description('Optional. Grant Managed Identity Operator on the shared UAMI.')
param grantManagedIdentityOperator bool = false

var roleDefinitionIds = {
  monitoringContributor: '749f88d5-cbae-40b8-bcfc-e573ddc772fa'
  logAnalyticsContributor: '92aaf0da-9dab-42b6-94a3-d43ce8d16293'
  managedIdentityOperator: 'f1a07417-d97a-45cb-824c-7a7467783830'
}

resource dataCollectionRule 'Microsoft.Insights/dataCollectionRules@2024-03-11' existing = {
  name: dataCollectionRuleName
}

resource userAssignedIdentity 'Microsoft.ManagedIdentity/userAssignedIdentities@2024-11-30' existing = if (!empty(userAssignedIdentityName)) {
  name: userAssignedIdentityName
}

resource monitoringContributor 'Microsoft.Authorization/roleAssignments@2022-04-01' = if (grantMonitoringContributor) {
  name: guid(
    dataCollectionRule.id,
    principalId,
    roleDefinitionIds.monitoringContributor
  )
  scope: dataCollectionRule
  properties: {
    principalId: principalId
    principalType: 'ServicePrincipal'
    roleDefinitionId: subscriptionResourceId(
      'Microsoft.Authorization/roleDefinitions',
      roleDefinitionIds.monitoringContributor
    )
  }
}

resource logAnalyticsContributor 'Microsoft.Authorization/roleAssignments@2022-04-01' = if (grantLogAnalyticsContributor) {
  name: guid(
    dataCollectionRule.id,
    principalId,
    roleDefinitionIds.logAnalyticsContributor
  )
  scope: dataCollectionRule
  properties: {
    principalId: principalId
    principalType: 'ServicePrincipal'
    roleDefinitionId: subscriptionResourceId(
      'Microsoft.Authorization/roleDefinitions',
      roleDefinitionIds.logAnalyticsContributor
    )
  }
}

resource managedIdentityOperator 'Microsoft.Authorization/roleAssignments@2022-04-01' = if (grantManagedIdentityOperator && !empty(userAssignedIdentityName)) {
  name: guid(
    userAssignedIdentity.id,
    principalId,
    roleDefinitionIds.managedIdentityOperator
  )
  scope: userAssignedIdentity
  properties: {
    principalId: principalId
    principalType: 'ServicePrincipal'
    roleDefinitionId: subscriptionResourceId(
      'Microsoft.Authorization/roleDefinitions',
      roleDefinitionIds.managedIdentityOperator
    )
  }
}