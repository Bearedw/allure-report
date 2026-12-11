# Builds an Allure HTML report from a local results directory and pushes it
# to this GitHub Pages repository. Does not touch the autotest CI workflow.
#
#   .\publish.ps1
#   .\publish.ps1 -Results D:\path\allure-results
#   .\publish.ps1 -Report D:\path\allure-report

[CmdletBinding()]
param(
    [string]$Results = "C:\Users\artha\Projects\autotest\playwright-automation\allure-results",
    [string]$Report,
    [string]$PlaywrightDir = "C:\Users\artha\Projects\autotest\playwright-automation"
)

$ErrorActionPreference = "Stop"
$RepoRoot = $PSScriptRoot
$generated = $null
$deleteGenerated = $false

function Fail([string]$Text) {
    throw $Text
}

try {
    if ($Report) {
        if (-not (Test-Path -LiteralPath $Report)) {
            Fail "Report directory not found: $Report"
        }
        $generated = (Resolve-Path -LiteralPath $Report).Path
    } else {
        if (-not (Test-Path -LiteralPath $Results)) {
            Fail "Results directory not found: $Results. Run the tests locally first, or pass -Results / -Report."
        }
        $Results = (Resolve-Path -LiteralPath $Results).Path
        $resultFiles = @(Get-ChildItem -LiteralPath $Results -File -ErrorAction SilentlyContinue)
        if ($resultFiles.Count -eq 0) {
            Fail "No files in $Results. Run the tests locally first."
        }
        if (-not (Get-Command java -ErrorAction SilentlyContinue)) {
            Fail "Java 8+ is required for allure generate."
        }
        $allurePkg = Join-Path $PlaywrightDir "node_modules\allure-commandline"
        if (-not (Test-Path -LiteralPath $allurePkg)) {
            Fail "allure-commandline is missing in $PlaywrightDir. Run npm ci there first."
        }

        $generated = Join-Path $env:TEMP ("allure-pages-" + [guid]::NewGuid().ToString("n"))
        $deleteGenerated = $true
        New-Item -ItemType Directory -Path $generated | Out-Null
        Write-Host "Generating report from $Results"
        & npx --prefix $PlaywrightDir allure generate $Results -o $generated --clean
        if ($LASTEXITCODE -ne 0) {
            Fail "allure generate failed with exit code $LASTEXITCODE"
        }
    }

    if (-not (Test-Path -LiteralPath (Join-Path $generated "index.html"))) {
        Fail "No index.html in $generated. Pass an allure-results directory or a generated allure-report."
    }

    $tooBig = @(Get-ChildItem -LiteralPath $generated -Recurse -File | Where-Object { $_.Length -ge 100MB })
    if ($tooBig.Count -gt 0) {
        $names = ($tooBig | ForEach-Object { $_.FullName }) -join [Environment]::NewLine
        Fail "GitHub rejects files of 100MB or larger:$([Environment]::NewLine)$names"
    }

    $keep = @(".git", ".nojekyll", ".gitignore", "README.md", "publish.ps1")
    Get-ChildItem -LiteralPath $RepoRoot -Force |
        Where-Object { $keep -notcontains $_.Name } |
        Remove-Item -Recurse -Force

    Get-ChildItem -LiteralPath $generated -Force | ForEach-Object {
        Copy-Item -LiteralPath $_.FullName -Destination (Join-Path $RepoRoot $_.Name) -Recurse -Force
    }
    New-Item -ItemType File -Path (Join-Path $RepoRoot ".nojekyll") -Force | Out-Null

    Set-Location -LiteralPath $RepoRoot
    git add --all
    $staged = @(git diff --cached --name-only)
    if ($staged.Count -eq 0) {
        Write-Host "Report matches what is already published."
        return
    }

    $stamp = Get-Date -Format "yyyy-MM-dd HH:mm"
    git commit -m "Publish Allure report ($stamp)"
    if ($LASTEXITCODE -ne 0) {
        Fail "git commit failed"
    }

    git push -u origin HEAD
    if ($LASTEXITCODE -ne 0) {
        Fail "git push failed"
    }

    Write-Host "Pushed. Pages rebuilds in about a minute: https://bearedw.github.io/allure-report/"
} finally {
    if ($deleteGenerated -and $generated -and (Test-Path -LiteralPath $generated)) {
        Remove-Item -LiteralPath $generated -Recurse -Force -ErrorAction SilentlyContinue
    }
}
