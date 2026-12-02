#Requires -Version 7.0

<#
.SYNOPSIS
    Fails when a policy assignment would be deployed with an ALZ Library placeholder value.

.DESCRIPTION
    The ALZ Library gives parameters that each deployment must set, such as the private DNS zone IDs of
    Deploy-Private-DNS-Zones or the Log Analytics workspace of Deploy-AzActivity-Log, a placeholder value in
    subscription 00000000-0000-0000-0000-000000000000. A placeholder that reaches Azure fails at remediation time, not
    at deployment time: a Deploy-Private-DNS-Zones reference with a placeholder zone ID fails to create the private DNS
    zone group (InvalidSubscriptionId).

    For each management group module (main.bicep with main.bicepparam), this script builds main.bicepparam and computes
    the parameters of each ALZ Library policy assignment that the module loads, as main.bicep does: the assignment's
    parPolicyAssignmentParameterOverrides entry is merged into the Library parameters with union(), which merges objects
    recursively and replaces strings and arrays. Property names are case-insensitive. The script reports every
    parameter whose value still contains the placeholder subscription.

    Assignments listed in managementGroupExcludedPolicyAssignments are not deployed and are skipped. A placeholder in an
    assignment deployed with enforcement mode Default is an error; with DoNotEnforce, it is a warning, because it is not
    remediated automatically. The enforcement mode is DoNotEnforce for assignments listed in
    managementGroupDoNotEnforcePolicyAssignments. Otherwise it is the override's enforcementMode, if main.bicep applies
    it, else the Library file's. Both lists are compared case-sensitively, as avm/ptn/alz/empty does.

    Run it after updating the ALZ Library version (Update-AlzLibraryReferences.ps1): a newer Library can add
    parameters with placeholder values that need an override.

.PARAMETER MgmtGroupsRoot
    Path to the management groups root directory. Defaults to '../mgmt-groups' relative to the script location.

.PARAMETER BicepPath
    Bicep CLI used to build the .bicepparam files. Defaults to 'bicep'.

.PARAMETER ExcludeModule
    Module directories, relative to MgmtGroupsRoot (for example 'landingzones/landingzones-corp'), that are not checked.

.EXAMPLE
    ./templates/core/governance/tooling/Test-AlzLibraryPlaceholderOverrides.ps1
#>

[CmdletBinding()]
param(
    [Parameter()]
    [string]$MgmtGroupsRoot = (Join-Path $PSScriptRoot '../mgmt-groups'),

    [Parameter()]
    [string]$BicepPath = 'bicep',

    [Parameter()]
    [string[]]$ExcludeModule = @()
)

$ErrorActionPreference = 'Stop'
$placeholderSubscription = '/subscriptions/00000000-0000-0000-0000-000000000000/'
# How main.bicep applies the enforcementMode of a parPolicyAssignmentParameterOverrides entry, in versions that do.
$enforcementModeOverridePattern = "contains\(\s*parPolicyAssignmentParameterOverrides\[policyAssignment\.name\]\s*,\s*'enforcementMode'\s*\)"

function Test-ArmProperty($Object, [string]$Name) {
    # Whether an ARM object has a property; property names are case-insensitive.
    return ($Object -is [System.Collections.IDictionary]) -and (@($Object.Keys) -contains $Name)
}

function Get-ArmProperty($Object, [string]$Name) {
    # The value of a property of an ARM object, or $null.
    if ($Object -is [System.Collections.IDictionary]) {
        foreach ($key in $Object.Keys) { if ($key -eq $Name) { return , $Object[$key] } }
    }
    return $null
}

function Merge-ArmObject($First, $Second) {
    # union() of two objects: a property of $Second replaces the property of $First with the same name, except that two
    # objects are merged recursively.
    $result = [ordered]@{}
    if ($First -is [System.Collections.IDictionary]) { foreach ($key in $First.Keys) { $result[$key] = $First[$key] } }
    if ($Second -is [System.Collections.IDictionary]) {
        foreach ($key in $Second.Keys) {
            $value = $Second[$key]
            if ($result.Contains($key)) {
                if ($result[$key] -is [System.Collections.IDictionary] -and $value -is [System.Collections.IDictionary]) { $value = Merge-ArmObject $result[$key] $value }
                $result.Remove($key)
            }
            $result[$key] = $value
        }
    }
    return $result
}

function Get-NameList($Config, [string]$Name) {
    # An assignment name list of the module configuration, such as managementGroupExcludedPolicyAssignments.
    return , [string[]]@(Get-ArmProperty $Config $Name | Where-Object { $null -ne $_ })
}

$findings = [System.Collections.Generic.List[object]]::new()
$checked = 0
foreach ($module in Get-ChildItem -Path $MgmtGroupsRoot -Recurse -Filter 'main.bicep' | Sort-Object FullName) {
    $moduleName = [IO.Path]::GetRelativePath($MgmtGroupsRoot, $module.DirectoryName).Replace('\', '/')
    if ($moduleName -in $ExcludeModule) { continue }
    $moduleText = Get-Content -Raw -Path $module.FullName
    $assignmentFiles = @([regex]::Matches($moduleText, "loadJsonContent\('([^']+\.alz_policy_assignment\.json)'\)") | ForEach-Object { $_.Groups[1].Value })
    if ($assignmentFiles.Count -eq 0) { continue }
    $appliesEnforcementModeOverride = $moduleText -match $enforcementModeOverridePattern

    $overrides = $null
    $config = $null
    $paramFile = Join-Path $module.DirectoryName 'main.bicepparam'
    if (Test-Path -Path $paramFile) {
        $built = & $BicepPath build-params $paramFile --stdout 2>$null
        if ($LASTEXITCODE -ne 0) { throw "bicep build-params failed for $paramFile" }
        $parameters = ((($built -join "`n") | ConvertFrom-Json).parametersJson | ConvertFrom-Json -AsHashtable -Depth 100).parameters
        $overrides = Get-ArmProperty (Get-ArmProperty $parameters 'parPolicyAssignmentParameterOverrides') 'value'
        $configName = [regex]::Match($moduleText, 'param\s+(\w+)\s+alzCoreType').Groups[1].Value
        if ($configName) { $config = Get-ArmProperty (Get-ArmProperty $parameters $configName) 'value' }
    }
    $excluded = Get-NameList $config 'managementGroupExcludedPolicyAssignments'
    $doNotEnforce = Get-NameList $config 'managementGroupDoNotEnforcePolicyAssignments'

    foreach ($file in $assignmentFiles) {
        $assignment = Get-Content -Raw -Path (Join-Path $module.DirectoryName $file) | ConvertFrom-Json -AsHashtable -Depth 100
        if ($excluded -ccontains $assignment.name) { continue }
        $checked++
        $override = Get-ArmProperty $overrides $assignment.name
        $assignmentParameters = Merge-ArmObject $assignment.properties.parameters (Get-ArmProperty $override 'parameters')
        $enforcementMode = $assignment.properties.enforcementMode ?? 'Default'
        if ($appliesEnforcementModeOverride -and (Test-ArmProperty $override 'enforcementMode')) { $enforcementMode = Get-ArmProperty $override 'enforcementMode' }
        if ($doNotEnforce -ccontains $assignment.name) { $enforcementMode = 'DoNotEnforce' }
        foreach ($name in $assignmentParameters.Keys) {
            if ((ConvertTo-Json -InputObject $assignmentParameters[$name] -Depth 100 -Compress) -match [regex]::Escape($placeholderSubscription)) {
                $findings.Add([pscustomobject]@{ Module = $moduleName; Assignment = $assignment.name; Parameter = $name; EnforcementMode = $enforcementMode })
            }
        }
    }
}

$warnings = @($findings | Where-Object EnforcementMode -EQ 'DoNotEnforce')
$errors = @($findings | Where-Object EnforcementMode -NE 'DoNotEnforce')
foreach ($finding in $warnings) {
    Write-Warning "$($finding.Module): $($finding.Assignment).$($finding.Parameter) has an ALZ Library placeholder value (DoNotEnforce)."
}
if ($errors.Count -gt 0) {
    $errors | Sort-Object Module, Assignment, Parameter | Format-Table -AutoSize | Out-String -Width 300 | Write-Host
    throw ("{0} policy assignment parameter(s) still have an ALZ Library placeholder value. Set them in parPolicyAssignmentParameterOverrides of the module's main.bicepparam, or set a zone ID parameter of Deploy-Private-DNS-Zones to '' to disable its references." -f $errors.Count)
}
Write-Host "No ALZ Library placeholder values in the enforced policy assignments ($checked checked) under $MgmtGroupsRoot."