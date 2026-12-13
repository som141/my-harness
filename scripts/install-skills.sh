#!/usr/bin/env bash
# my-harness 추천 스킬 프리셋 원클릭 설치 스크립트 (Linux / macOS / WSL)
# 사용법:
#   ./scripts/install-skills.sh --dry-run core media
#   ./scripts/install-skills.sh --global core backend-msa
#   ./scripts/install-skills.sh --optional media

set -euo pipefail

DRY_RUN=0
GLOBAL_FLAG=""
INCLUDE_OPTIONAL=0
PRESETS=()

for arg in "$@"; do
  case "$arg" in
    --dry-run) DRY_RUN=1 ;;
    --global|-g) GLOBAL_FLAG="-g" ;;
    --optional) INCLUDE_OPTIONAL=1 ;;
    core|fullstack|backend-msa|media) PRESETS+=("$arg") ;;
    -h|--help)
      echo "Usage: $0 [--dry-run] [--global] [--optional] [core|fullstack|backend-msa|media ...]"
      exit 0
      ;;
    *)
      echo "Unknown option or preset: $arg" >&2
      exit 1
      ;;
  esac
done

if [[ "${#PRESETS[@]}" -eq 0 ]]; then
  PRESETS=("core")
fi

has_preset() {
  local target="$1"
  for p in "${PRESETS[@]}"; do
    if [[ "$p" == "$target" ]]; then return 0; fi
    if [[ "$target" == "core" && ("$p" == "fullstack" || "$p" == "backend-msa") ]]; then return 0; fi
  done
  return 1
}

run_cmd() {
  local label="$1"
  shift
  echo ""
  echo "[${label}]"
  if [[ -n "${GLOBAL_FLAG}" ]]; then
    echo "  npx $* ${GLOBAL_FLAG}"
    if [[ "${DRY_RUN}" -eq 0 ]]; then npx "$@" "${GLOBAL_FLAG}"; fi
  else
    echo "  npx $*"
    if [[ "${DRY_RUN}" -eq 0 ]]; then npx "$@"; fi
  fi
}

echo "=== Selected Presets: ${PRESETS[*]} (dry_run=${DRY_RUN}, global=${GLOBAL_FLAG:-none}, optional=${INCLUDE_OPTIONAL}) ==="

if has_preset "core"; then
  run_cmd "core: pstack" skills add backnotprop/pstack
  run_cmd "core: find-skills" skills add vercel-labs/skills --skill find-skills
  run_cmd "core: anthropics/skills (docs & meta)" skills add anthropics/skills --skill skill-creator --skill mcp-builder --skill pdf --skill docx --skill xlsx
  run_cmd "core: trailofbits/skills (security)" skills add trailofbits/skills
  run_cmd "core: mattpocock/skills (planning/eng)" skills add mattpocock/skills
fi

if has_preset "fullstack"; then
  run_cmd "fullstack: vercel-labs/agent-skills" skills add vercel-labs/agent-skills --skill vercel-react-best-practices --skill web-design-guidelines
  run_cmd "fullstack: anthropics frontend & webapp-testing" skills add anthropics/skills --skill frontend-design --skill webapp-testing
  run_cmd "fullstack: pbakaus/impeccable" skills add pbakaus/impeccable
  run_cmd "fullstack: nextlevelbuilder/ui-ux-pro-max-skill" skills add nextlevelbuilder/ui-ux-pro-max-skill
  run_cmd "fullstack: emilkowalski/skills" skills add emilkowalski/skills
  run_cmd "fullstack: vercel-labs/agent-browser" skills add vercel-labs/agent-browser
  if [[ "${INCLUDE_OPTIONAL}" -eq 1 ]]; then
    run_cmd "fullstack(optional): expo/skills" skills add expo/skills
    run_cmd "fullstack(optional): coreyhaines31/marketingskills" skills add coreyhaines31/marketingskills
  fi
fi

if has_preset "backend-msa"; then
  run_cmd "backend-msa: supabase/agent-skills (postgres)" skills add supabase/agent-skills --skill supabase-postgres-best-practices
  run_cmd "backend-msa: addyosmani/agent-skills (api/obs/sec)" skills add addyosmani/agent-skills --skill api-and-interface-design --skill observability-and-instrumentation --skill security-and-hardening
  run_cmd "backend-msa: microsoft/playwright-cli" skills add microsoft/playwright-cli
  if [[ "${INCLUDE_OPTIONAL}" -eq 1 ]]; then
    run_cmd "backend-msa(optional): cloudflare/skills" skills add cloudflare/skills
  fi
fi

if has_preset "media"; then
  run_cmd "media: JimLiu/baoyu-skills (image/infographic/slide)" skills add JimLiu/baoyu-skills --skill baoyu-image-gen --skill baoyu-infographic --skill baoyu-diagram --skill baoyu-cover-image --skill baoyu-slide-deck --skill baoyu-compress-image
  run_cmd "media: remotion-dev/skills (video/captions/render)" skills add remotion-dev/skills --skill remotion-best-practices --skill remotion-create --skill remotion-captions --skill remotion-multimedia --skill remotion-render --skill remotion-saas
  run_cmd "media: anthropics/skills (canvas/art/gif/pptx)" skills add anthropics/skills --skill canvas-design --skill algorithmic-art --skill slack-gif-creator --skill pptx --skill theme-factory
  if [[ "${INCLUDE_OPTIONAL}" -eq 1 ]]; then
    run_cmd "media(optional): elevenlabs/skills" skills add elevenlabs/skills
    run_cmd "media(optional): inference-sh/skills" skills add inference-sh/skills
  fi
fi

if has_preset "media"; then
  echo ""
  echo "[TIP] 대형 영상 프로덕션 스튜디오가 필요하면 별도로 클론하세요:"
  echo "  git clone https://github.com/OpenMontageInc/OpenMontage.git"
fi
if has_preset "core"; then
  echo ""
  echo "[NEXT] 설치 후 메인 에이전트 세션에서 /setup-pstack 을 실행해 3사 모델 슬러그를 등록하세요."
fi
