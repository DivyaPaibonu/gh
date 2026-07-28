<#
.SYNOPSIS
  Authenticate gh CLI using a GitHub App PEM (sets GH_TOKEN for current session).

.EXAMPLE
  . .\scripts\auth-with-pem.ps1 -AppId "123" -InstallationId "456" -PemPath ".secrets\github-app.pem"
  gh pr list
#>

[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)][string]$AppId,
    [Parameter(Mandatory = $true)][string]$InstallationId,
    [Parameter(Mandatory = $true)][string]$PemPath
)

$ErrorActionPreference = "Stop"

if (-not (Get-Command gh -ErrorAction SilentlyContinue)) {
    throw "GitHub CLI (gh) is not installed. https://cli.github.com/"
}
if (-not (Get-Command python -ErrorAction SilentlyContinue)) {
    throw "Python is required for JWT signing from the PEM."
}

$token = python "$PSScriptRoot\get_token_from_pem.py" `
    --app-id $AppId `
    --installation-id $InstallationId `
    --pem-path $PemPath

if (-not $token) {
    throw "Failed to obtain installation token."
}

$env:GH_TOKEN = $token.Trim()
Write-Host "GH_TOKEN set for this PowerShell session (GitHub App installation token)."
Write-Host "Token expires in ~1 hour. Re-run this script to refresh."
gh api user -q .login 2>$null
if ($LASTEXITCODE -ne 0) {
    # App tokens often cannot call /user; verify via /installation instead
    gh api installation -q .account.login
}
