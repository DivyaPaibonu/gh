<#
.SYNOPSIS
  Full git + gh flow: auth with PEM, branch, commit, push, open PR, enable auto-merge.

.EXAMPLE
  .\scripts\git-flow.ps1 `
    -AppId "123456" `
    -InstallationId "987654" `
    -PemPath ".secrets\github-app.pem" `
    -Repo "OWNER/gh-demo" `
    -BaseBranch "main" `
    -CommitMessage "chore: bump greeting" `
    -PrTitle "[feat] Demo automated PR" `
    -EnableAutoMerge
#>

[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)][string]$AppId,
    [Parameter(Mandatory = $true)][string]$InstallationId,
    [Parameter(Mandatory = $true)][string]$PemPath,
    [Parameter(Mandatory = $true)][string]$Repo,
    [string]$BaseBranch = "main",
    [string]$BranchName = "",
    [string]$CommitMessage = "chore: automated change from git-flow",
    [string]$PrTitle = "[feat] Automated PR from git-flow",
    [string]$PrBody = "## Summary`nAutomated PR created via gh + GitHub App PEM auth.`n`n## Test plan`n- [ ] CI passes`n- [ ] Auto-merge completes",
    [switch]$EnableAutoMerge,
    [ValidateSet("squash", "merge", "rebase")][string]$MergeMethod = "squash",
    [switch]$SkipCommit
)

$ErrorActionPreference = "Stop"

function Assert-Command([string]$Name) {
    if (-not (Get-Command $Name -ErrorAction SilentlyContinue)) {
        throw "'$Name' is not installed or not on PATH. Install GitHub CLI: https://cli.github.com/"
    }
}

Assert-Command "git"
Assert-Command "gh"
Assert-Command "python"

if (-not $BranchName) {
    $stamp = Get-Date -Format "yyyyMMdd-HHmmss"
    $BranchName = "auto/demo-$stamp"
}

Write-Host "==> Exchanging PEM for installation token..."
$token = python "$PSScriptRoot\get_token_from_pem.py" `
    --app-id $AppId `
    --installation-id $InstallationId `
    --pem-path $PemPath

if (-not $token) {
    throw "Failed to obtain installation token from PEM."
}

$env:GH_TOKEN = $token.Trim()
Write-Host "==> Authenticated as GitHub App installation (token set in GH_TOKEN)"

Write-Host "==> Creating branch: $BranchName"
git fetch origin $BaseBranch
git checkout -B $BranchName "origin/$BaseBranch"

if (-not $SkipCommit) {
    # Tiny deterministic change so there is always a diff to PR
    $versionFile = Join-Path (Get-Location) "app\version.txt"
    $stamp = Get-Date -Format "o"
    Set-Content -Path $versionFile -Value "auto-bump $stamp" -Encoding utf8
    git add $versionFile
    git commit -m $CommitMessage
}

Write-Host "==> Pushing branch..."
git push -u origin HEAD

Write-Host "==> Creating pull request..."
$prUrl = gh pr create `
    --repo $Repo `
    --base $BaseBranch `
    --head $BranchName `
    --title $PrTitle `
    --body $PrBody

Write-Host "PR created: $prUrl"

if ($EnableAutoMerge) {
    Write-Host "==> Enabling auto-merge ($MergeMethod)..."
    # Requires: repo Settings -> General -> Allow auto-merge
    gh pr merge $prUrl --repo $Repo --auto --$MergeMethod
    Write-Host "Auto-merge enabled. PR will merge when checks pass."
}

Write-Host "==> Done"
Write-Output $prUrl
