<#
.SYNOPSIS
Installs the shared AI skills.
.DESCRIPTION
Installs the selected GitHub and .NET skills from their main branches into a common directory.
.PARAMETER Path
The destination directory.
.EXAMPLE
./Scripts/Install-SharedSkills.ps1 -Path (Join-Path $env:LOCAL_DEV_DIR 'AI' 'skills')
.OUTPUTS
System.String. The selected .NET package names.
.NOTES
Requires an authenticated GitHub CLI with the skill command.
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory)]
    [string]$Path
)

$ErrorActionPreference = 'Stop'
$PSNativeCommandUseErrorActionPreference = $true

$dotnetPackages = @(
    'dotnet'
    'dotnet-advanced'
    'dotnet-ai'
    'dotnet-aspnetcore'
    'dotnet-blazor'
    'dotnet-data'
    'dotnet-diag'
    'dotnet-msbuild'
    'dotnet-nuget'
    'dotnet-upgrade'
    'dotnet-template-engine'
    'dotnet-test'
    'dotnet-test-migration'
    'dotnet11'
)
$dotnetSkillPaths = gh api 'repos/dotnet/skills/git/trees/main?recursive=1' --jq '.tree[] | select(.path | endswith("/SKILL.md")) | .path'

gh skill install github/gh-stack skills/gh-stack@main --dir $Path --force | Out-Host
foreach ($skillPackage in $dotnetPackages) {
    foreach ($skillPath in ($dotnetSkillPaths | Where-Object { $_.StartsWith("plugins/$skillPackage/skills/") })) {
        gh skill install dotnet/skills "$skillPath@main" --dir $Path --force | Out-Host
    }
}

$dotnetPackages
