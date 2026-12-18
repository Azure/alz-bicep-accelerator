#Requires -Version 7.0

[CmdletBinding()]
param(
    [string]$RepositoryRoot = (Split-Path -Parent $PSScriptRoot)
)

$ErrorActionPreference = 'Stop'
$bicepCommand = Get-Command bicep -ErrorAction SilentlyContinue
$azureCliCommand = Get-Command az -ErrorAction SilentlyContinue
if (-not $bicepCommand -and -not $azureCliCommand) {
    throw 'Install Bicep CLI or Azure CLI with Bicep to run this check.'
}

$moduleRoot = Join-Path $RepositoryRoot 'templates/core/governance/mgmt-groups'
$templates = @(Get-ChildItem -LiteralPath $moduleRoot -Recurse -Filter main.bicep -File)
if ($templates.Count -eq 0) {
    throw 'No governance management-group templates were found.'
}

foreach ($file in $templates) {
    if ($bicepCommand) {
        $compiled = & $bicepCommand.Source build $file.FullName --stdout
    } else {
        $compiled = & $azureCliCommand.Source bicep build --file $file.FullName --stdout --only-show-errors
    }
    if ($LASTEXITCODE -ne 0) {
        throw "Bicep compilation failed: $($file.FullName)"
    }

    $template = ($compiled -join "`n") | ConvertFrom-Json -Depth 100
    $sourceScope = $template.variables.libraryRootManagementGroupName
    if ($sourceScope -notlike '*managementGroupLibraryRootName*' -or $sourceScope -notlike "*'alz'*") {
        throw "Missing source-library input or alz default: $($file.FullName)"
    }

    $assignmentLoop = @($template.variables.copy | Where-Object name -eq 'alzPolicyAssignmentsWithOverrides')
    if ($assignmentLoop.Count -ne 1) {
        throw "Expected one policy assignment variable-copy loop: $($file.FullName)"
    }
    $references = [regex]::Matches($assignmentLoop[0].input, "variables\('libraryRootManagementGroupName'\)").Count
    if ($references -ne 2) {
        throw "Both policy assignment branches must use the source-library root: $($file.FullName)"
    }

    if ($null -eq $template.definitions.alzCoreType.properties.managementGroupLibraryRootName) {
        throw "The source-library root is missing from the shared configuration type: $($file.FullName)"
    }

    Write-Output "PASS $([IO.Path]::GetRelativePath($RepositoryRoot, $file.FullName))"
}

Write-Output "Validated source-library scope wiring in $($templates.Count) governance templates."

$fixtures = @(Get-ChildItem -LiteralPath (Join-Path $RepositoryRoot 'tests/library-scope') -Filter '*.bicepparam' -File)
if ($fixtures.Count -eq 0) {
    throw 'No custom source-library parameter fixtures were found.'
}
foreach ($file in $fixtures) {
    if ($bicepCommand) {
        $null = & $bicepCommand.Source build-params $file.FullName --stdout
    } else {
        $null = & $azureCliCommand.Source bicep build-params --file $file.FullName --stdout --only-show-errors
    }
    if ($LASTEXITCODE -ne 0) {
        throw "Custom source-library parameters failed compilation: $($file.FullName)"
    }
    Write-Output "PASS $([IO.Path]::GetRelativePath($RepositoryRoot, $file.FullName))"
}

Write-Output "Validated $($fixtures.Count) custom source-library parameter fixtures."