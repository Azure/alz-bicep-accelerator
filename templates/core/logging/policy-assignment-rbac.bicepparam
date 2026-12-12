using './policy-assignment-rbac.bicep'

param parLandingZonesManagementGroupName = '{{management_group_id_prefix}}{{management_group_landing_zones_id||landingzones}}{{management_group_id_postfix}}'

param parMgmtLoggingResourceGroup = '{{resource_group_logging_name_prefix||rg-alz-logging}}-{{primary_location}}'

param parDataCollectionRuleVMInsightsName = 'dcr-vmi-alz-{{primary_location}}'

param parDataCollectionRuleChangeTrackingName = 'dcr-ct-alz-{{primary_location}}'

param parDataCollectionRuleMDFCSQLName = 'dcr-mdfcsql-alz-{{primary_location}}'

param parUserAssignedIdentityName = 'mi-alz-{{primary_location}}'

param parManagementGroupExcludedPolicyAssignments = []