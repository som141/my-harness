<#
.SYNOPSIS
    my-harness 킷 자체 무결성 자가 검증 스크립트
.DESCRIPTION
    1. 필수 문서·템플릿 파일 존재 확인
    2. 모든 마크다운 내부 상대 경로 링크 깨짐 검사
    3. PowerShell 스크립트/템플릿 구문 파싱 검사
#>
$ErrorActionPreference = "Stop"
$RepoRoot = Resolve-Path (Join-Path $PSScriptRoot "..")
$Errors = @()

$RequiredFiles = @(
    "README.md",
    "BOOTSTRAP.md",
    "docs\ORCA_PSTACK_ORCHESTRATION.md",
    "docs\HARNESS_LOOP_AND_FAILURES.md",
    "docs\MODEL_ROUTING.md",
    "docs\SKILL_STACK.md",
    "scripts\install-skills.ps1",
    "scripts\install-skills.sh",
    "templates\AGENTS.md.tmpl",
    "templates\PRD.md.tmpl",
    "templates\ARCH.md.tmpl",
    "templates\HARNESS.md.tmpl",
    "templates\RUN_STATE.md.tmpl",
    "templates\prompts\01-planner.md",
    "templates\prompts\02-architect.md",
    "templates\prompts\03-coordinator.md",
    "templates\prompts\04-worker-kickoff.md",
    "templates\prompts\05-verifier-kickoff.md",
    "templates\scripts\verify.ps1.tmpl",
    "templates\scripts\verify.sh.tmpl"
)

Write-Output "=== [1/3] Required Files Check ==="
foreach ($rel in $RequiredFiles) {
    $full = Join-Path $RepoRoot $rel
    if (-not (Test-Path $full)) {
        $Errors += "Missing required file: $rel"
    }
}
Write-Output "Checked $($RequiredFiles.Count) required files."

Write-Output "`n=== [2/3] Markdown Relative Links Check ==="
$MdFiles = Get-ChildItem $RepoRoot -Recurse -Filter "*.md" | Where-Object { $_.FullName -notmatch '\\\.git\\' }
$LinkCount = 0
$Regex = [regex]'\[[^\]]+\]\(([^)]+)\)'

foreach ($md in $MdFiles) {
    $content = Get-Content -LiteralPath $md.FullName -Raw
    foreach ($m in $Regex.Matches($content)) {
        $target = $m.Groups[1].Value.Trim()
        if ($target -match '^(https?://|mailto:|#|file://)') { continue }
        $clean = ($target -split '#')[0]
        if ([string]::IsNullOrWhiteSpace($clean)) { continue }
        $LinkCount++
        $resolved = Join-Path $md.DirectoryName $clean
        if (-not (Test-Path $resolved)) {
            $relMd = $md.FullName.Substring($RepoRoot.Path.Length + 1)
            $Errors += "Broken link in ${relMd}: ($target)"
        }
    }
}
Write-Output "Checked $LinkCount relative links across $($MdFiles.Count) markdown files."

Write-Output "`n=== [3/3] PowerShell Syntax Parse Check ==="
$PsFiles = @(
    (Join-Path $RepoRoot "scripts\check-harness-kit.ps1"),
    (Join-Path $RepoRoot "scripts\install-skills.ps1"),
    (Join-Path $RepoRoot "templates\scripts\verify.ps1.tmpl")
)
foreach ($ps in $PsFiles) {
    $tokens = $null
    $parseErrors = $null
    [System.Management.Automation.Language.Parser]::ParseFile($ps, [ref]$tokens, [ref]$parseErrors) | Out-Null
    if ($parseErrors -and $parseErrors.Count -gt 0) {
        foreach ($pe in $parseErrors) {
            $Errors += "PowerShell parse error in ${ps}:$($pe.Extent.StartLineNumber) - $($pe.Message)"
        }
    }
}
Write-Output "Parsed $($PsFiles.Count) PowerShell files."

Write-Output "`n=== SUMMARY ==="
if ($Errors.Count -gt 0) {
    foreach ($e in $Errors) { Write-Output "[FAIL] $e" }
    exit 1
}

Write-Output "[PASS] All harness kit integrity checks passed."
exit 0
