<#
.SYNOPSIS
    my-harness 추천 스킬 프리셋 원클릭 설치 스크립트 (Windows PowerShell)
.DESCRIPTION
    docs/SKILL_STACK.md의 검증된 프리셋(core, fullstack, backend-msa, media)을
    npx skills CLI로 설치합니다. -DryRun으로 먼저 실행 명령을 확인할 수 있습니다.
.EXAMPLE
    .\scripts\install-skills.ps1 -Preset core,media -DryRun
    .\scripts\install-skills.ps1 -Preset core,backend-msa -Global
    .\scripts\install-skills.ps1 -Preset media -IncludeOptional
#>
param(
    [string[]]$Preset = @("core"),

    [switch]$Global,
    [switch]$IncludeOptional,
    [switch]$DryRun
)

$ErrorActionPreference = "Stop"

$AllowedPresets = @("core", "fullstack", "backend-msa", "media")
$NormalizedPresets = @()
foreach ($raw in $Preset) {
    foreach ($part in ($raw -split ',')) {
        $trimmed = $part.Trim()
        if ([string]::IsNullOrWhiteSpace($trimmed)) { continue }
        if ($AllowedPresets -notcontains $trimmed) {
            throw "지원하지 않는 프리셋입니다: '$trimmed'. 사용 가능: $($AllowedPresets -join ', ')"
        }
        $NormalizedPresets += $trimmed
    }
}
if ($NormalizedPresets.Count -eq 0) { $NormalizedPresets = @("core") }

$GlobalFlag = if ($Global) { @("-g") } else { @() }
$Queue = New-Object System.Collections.Generic.List[object]

function Add-SkillCmd {
    param([string]$Label, [string[]]$ArgsList)
    $Queue.Add([PSCustomObject]@{ Label = $Label; Args = $ArgsList })
}

$Expanded = New-Object System.Collections.Generic.HashSet[string]
foreach ($p in $NormalizedPresets) {
    [void]$Expanded.Add($p)
    if ($p -eq "fullstack" -or $p -eq "backend-msa") {
        [void]$Expanded.Add("core")
    }
}

if ($Expanded.Contains("core")) {
    Add-SkillCmd "core: pstack (메인 오케스트레이션/검증 코어)" @("skills", "add", "backnotprop/pstack")
    Add-SkillCmd "core: find-skills (메타 스킬 검색기)" @("skills", "add", "vercel-labs/skills", "--skill", "find-skills")
    Add-SkillCmd "core: anthropics/skills (문서·스킬·MCP 제작)" @("skills", "add", "anthropics/skills", "--skill", "skill-creator", "--skill", "mcp-builder", "--skill", "pdf", "--skill", "docx", "--skill", "xlsx")
    Add-SkillCmd "core: trailofbits/skills (Stage 5 보안 감사)" @("skills", "add", "trailofbits/skills")
    Add-SkillCmd "core: mattpocock/skills (기획 인터뷰/엔지니어링 선택)" @("skills", "add", "mattpocock/skills")
}

if ($Expanded.Contains("fullstack")) {
    Add-SkillCmd "fullstack: vercel-labs/agent-skills (React/Next 성능·웹가이드)" @("skills", "add", "vercel-labs/agent-skills", "--skill", "vercel-react-best-practices", "--skill", "web-design-guidelines")
    Add-SkillCmd "fullstack: anthropics/skills frontend-design & webapp-testing" @("skills", "add", "anthropics/skills", "--skill", "frontend-design", "--skill", "webapp-testing")
    Add-SkillCmd "fullstack: pbakaus/impeccable (AI 슬롭 UI 교정)" @("skills", "add", "pbakaus/impeccable")
    Add-SkillCmd "fullstack: nextlevelbuilder/ui-ux-pro-max-skill (UI/UX 디자인 DB)" @("skills", "add", "nextlevelbuilder/ui-ux-pro-max-skill")
    Add-SkillCmd "fullstack: emilkowalski/skills (애니메이션/디테일)" @("skills", "add", "emilkowalski/skills")
    Add-SkillCmd "fullstack: vercel-labs/agent-browser (브라우저 자동화)" @("skills", "add", "vercel-labs/agent-browser")
    if ($IncludeOptional) {
        Add-SkillCmd "fullstack(optional): expo/skills (모바일)" @("skills", "add", "expo/skills")
        Add-SkillCmd "fullstack(optional): coreyhaines31/marketingskills (런칭/SEO/CRO)" @("skills", "add", "coreyhaines31/marketingskills")
    }
}

if ($Expanded.Contains("backend-msa")) {
    Add-SkillCmd "backend-msa: supabase/agent-skills (PostgreSQL 최적화·RLS)" @("skills", "add", "supabase/agent-skills", "--skill", "supabase-postgres-best-practices")
    Add-SkillCmd "backend-msa: addyosmani/agent-skills (API·관측성·보안)" @("skills", "add", "addyosmani/agent-skills", "--skill", "api-and-interface-design", "--skill", "observability-and-instrumentation", "--skill", "security-and-hardening")
    Add-SkillCmd "backend-msa: microsoft/playwright-cli (E2E 테스트)" @("skills", "add", "microsoft/playwright-cli")
    if ($IncludeOptional) {
        Add-SkillCmd "backend-msa(optional): cloudflare/skills (Workers/Edge)" @("skills", "add", "cloudflare/skills")
    }
}

if ($Expanded.Contains("media")) {
    Add-SkillCmd "media: JimLiu/baoyu-skills (이미지·인포그래픽·다이어그램·슬라이드)" @("skills", "add", "JimLiu/baoyu-skills", "--skill", "baoyu-image-gen", "--skill", "baoyu-infographic", "--skill", "baoyu-diagram", "--skill", "baoyu-cover-image", "--skill", "baoyu-slide-deck", "--skill", "baoyu-compress-image")
    Add-SkillCmd "media: remotion-dev/skills (React 모션그래픽·자막·MP4 렌더링)" @("skills", "add", "remotion-dev/skills", "--skill", "remotion-best-practices", "--skill", "remotion-create", "--skill", "remotion-captions", "--skill", "remotion-multimedia", "--skill", "remotion-render", "--skill", "remotion-saas")
    Add-SkillCmd "media: anthropics/skills (캔버스·제너레이티브아트·GIF·PPTX)" @("skills", "add", "anthropics/skills", "--skill", "canvas-design", "--skill", "algorithmic-art", "--skill", "slack-gif-creator", "--skill", "pptx", "--skill", "theme-factory")
    if ($IncludeOptional) {
        Add-SkillCmd "media(optional): elevenlabs/skills (음성 합성/더빙/SFX)" @("skills", "add", "elevenlabs/skills")
        Add-SkillCmd "media(optional): inference-sh/skills (FLUX/Veo/Kling API)" @("skills", "add", "inference-sh/skills")
    }
}

Write-Output "=== Selected Presets: $($Expanded -join ', ') (Global=$Global, DryRun=$DryRun, Optional=$IncludeOptional) ==="
foreach ($item in $Queue) {
    $fullArgs = $item.Args + $GlobalFlag
    $display = "npx " + ($fullArgs -join " ")
    Write-Output "`n[$($item.Label)]"
    Write-Output "  $display"
    if (-not $DryRun) {
        & npx @fullArgs
        if ($LASTEXITCODE -ne 0) {
            Write-Warning "설치 중 오류 발생 (exit=$LASTEXITCODE): $display"
        }
    }
}

if ($Expanded.Contains("media")) {
    Write-Output "`n[TIP] 대형 영상 프로덕션 파이프라인이 필요하면 별도 스튜디오 레포를 클론해 연동하세요:"
    Write-Output "  git clone https://github.com/OpenMontageInc/OpenMontage.git"
}
if ($Expanded.Contains("core")) {
    Write-Output "`n[NEXT] 설치 후 메인 에이전트 세션에서 /setup-pstack 을 실행해 3사 모델 슬러그를 등록하세요."
}
