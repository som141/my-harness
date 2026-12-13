# 추천 Agent Skills 카탈로그 & 프리셋 가이드 (`SKILL_STACK`)

> **기준 시점**: 2026-12-13 GitHub 실측 확인 기준 (`npx skills` / `skills.sh` 표준 `SKILL.md` 호환)
> **핵심 원칙**: 대형 워크플로 프레임워크(`pstack`, `superpowers`, `gstack` 등)를 한꺼번에 통째 설치하면 지시문이 충돌하고 컨텍스트가 오염됩니다.
> **메인 오케스트레이션 코어는 `backnotprop/pstack` 1개로 고정하고, 나머지 분야별 스킬은 필요한 것만 `--skill`로 골라 붙입니다.**

---

## 1. 한눈에 보는 4대 추천 프리셋 (`core` / `fullstack` / `backend-msa` / `media`)

| 프리셋 ID | 이름 | 추천 용도 | 포함 핵심 스킬셋 |
| :--- | :--- | :--- | :--- |
| **`core`** (프리셋 A) | 슬림 정석 기본팩 | 모든 프로젝트의 기본 베이스 (충돌 0%) | `backnotprop/pstack`, `mattpocock/skills`(기획 인터뷰 보완), `trailofbits/skills`(보안 검증), `vercel-labs/skills`(`find-skills`), `anthropics/skills`(문서·스킬제작) |
| **`fullstack`** (프리셋 B) | 풀스택 웹/앱 서비스팩 | SaaS · 메신저 · 웹/모바일 앱 제작 | `core` + `vercel-labs/agent-skills`, `pbakaus/impeccable`, `nextlevelbuilder/ui-ux-pro-max-skill`, `emilkowalski/skills`, `vercel-labs/agent-browser`, (선택: `expo/skills`, `coreyhaines31/marketingskills`) |
| **`backend-msa`** (프리셋 C) | 백엔드·MSA·인프라 특화팩 | Spring/Node 분산 서버·DB·운영(`dis` 등) | `core` + `supabase/agent-skills`(`postgres-best-practices`), `addyosmani/agent-skills`(API·관측성·보안), `microsoft/playwright-cli` |
| **`media`** (프리셋 D) | **이미지·동영상 스튜디오팩** | 프로모션 영상·설명 비디오·인포그래픽·슬라이드·에셋 제작 | `JimLiu/baoyu-skills`(이미지·인포그래픽·다이어그램·슬라이드), `remotion-dev/skills`(React 프로그래밍 영상·자막·렌더링), `anthropics/skills`(`canvas-design`, `algorithmic-art`, `slack-gif-creator`, `pptx`), (선택: `OpenMontageInc/OpenMontage`, `elevenlabs/skills`, `inference-sh/skills`) |

### 원클릭 프리셋 설치 (드라이런 지원)

```powershell
# Windows PowerShell — 명령 미리보기(-DryRun) 후 실제 설치
.\scripts\install-skills.ps1 -Preset core,media -DryRun
.\scripts\install-skills.ps1 -Preset core,media
```

```bash
# Linux / macOS / WSL
./scripts/install-skills.sh --dry-run core media
./scripts/install-skills.sh core media
```

---

## 2. 분야별 인기 · 검증 스킬 카탈로그

### 2-1. 코어 엔지니어링 & 워크플로 (메인 엔진 — 택 1 권장)

| 리포지토리 | GitHub ★ | 핵심 역할 & 대표 스킬 | `my-harness` 궁합 |
| :--- | ---: | :--- | :--- |
| `backnotprop/pstack` | 7,078 | Cursor `@poteto` 공식 미러. 22개 플레이북, `/interrogate`, `/create-verification-skill`, `/correct`, `/no-prose` | ⭐ **메인 코어** (Orca 역할 분리 완료) |
| `mattpocock/skills` | 345,985 | 실전 엔지니어링(`grill-me` 기획 인터뷰, PRD, TDD, 타입/리팩터링) | 🟢 기획/인터뷰 스킬 부분 도입 추천 |
| `obra/superpowers` | 337,045 | 브레인스토밍→스펙→계획→Red/Green TDD→서브에이전트 방법론 | 🟡 Track A(단일 세션)에 적합, Orca와 중복 주의 |
| `garrytan/gstack` | 143,830 | 스타트업 역할 전환(`/office-hours`, `/plan-ceo-review`, `/qa`, `/browse`, `/guard`) | 🟡 기획·`/guard` 개념만 선택 차용 |
| `addyosmani/agent-skills` | 124,452 | `spec-driven-development`, `api-and-interface-design`, `observability-and-instrumentation`, `security-and-hardening` | 🟢 필요한 개별 스킬만 핀포인트 도입 |
| `EveryInc/compound-engineering-plugin` | 26,441 | 작업할수록 코드 품질이 복리로 축적되는 리뷰·학습 루프 | 🟡 `pstack` `/reflect`·`/correct`와 중복 |

### 2-2. 프론트엔드 · UI/UX · 디자인

| 리포지토리 | GitHub ★ | 핵심 역할 & 대표 스킬 | 적용 Stage |
| :--- | ---: | :--- | :--- |
| `anthropics/skills` (`frontend-design`) | 207,589 | AI 티 나는 일반 템플릿 탈피, 의도된 타이포그래피·색상·레이아웃 | Stage 4 UI 워커 |
| `nextlevelbuilder/ui-ux-pro-max-skill` | 163,141 | 로컬 디자인 인텔리전스 DB(스타일·팔레트·폰트 페어링·레이아웃 검색) | Stage 1~2 디자인 기획 |
| `pbakaus/impeccable` | 125,942 | 디자인 교정 어휘(`/impeccable polish`, `bolder`, `critique`, `audit`) | Stage 4~5 UI 폴리싱·감사 |
| `emilkowalski/skills` | 65,061 | 마이크로인터랙션·애니메이션·디테일 디자인 엔지니어링 | Stage 5 UI 마감 리뷰 |
| `vercel-labs/agent-skills` | 35,878 | `vercel-react-best-practices`, `web-design-guidelines`(접근성·WCAG) | React/Next.js 워커 필수 |

### 2-3. 브라우저 자동화 · E2E · QA

| 리포지토리 | GitHub ★ | 핵심 역할 | 적용 Stage |
| :--- | ---: | :--- | :--- |
| `vercel-labs/agent-browser` | 56,200 | AI 에이전트용 초고속 헤드리스 브라우저 CLI (탐색·스크린샷·디버깅) | Stage 5 통합 E2E |
| `microsoft/playwright-cli` | 15,994 | Microsoft 공식 Playwright CLI (셀렉터 검사·E2E 코드 생성·스크린샷) | Playwright 테스트 프로젝트 |
| `anthropics/skills` (`webapp-testing`) | 207,589 | 로컬 웹앱 구동·UI 회귀 검증 절차 | Stage 3~5 검증 워커 |

> 참고: Orca 내부 작업 시 가벼운 화면 확인은 Orca 내장 브라우저(`orca browser`)를 우선 사용하고, CI 재현 코드나 자동화 파이프라인에는 `playwright-cli` 또는 `agent-browser`를 결합합니다.

### 2-4. 보안 감사 · 정적 분석

| 리포지토리 | GitHub ★ | 핵심 역할 | 적용 Stage |
| :--- | ---: | :--- | :--- |
| `trailofbits/skills` | 8,793 | Trail of Bits 공식 보안 감사, CodeQL/Semgrep 정적 분석, `insecure-defaults`, CVSS 분석 | ⭐ **Stage 5 교차 검증 워커(GPT/Codex `XHigh`)** |
| `addyosmani/agent-skills` (`security-and-hardening`) | 124,452 | 애플리케이션 보안 하드닝 체크리스트 | Stage 2 설계 · Stage 5 리뷰 |

### 2-5. 백엔드 · DB · 클라우드 · 모바일

| 리포지토리 | GitHub ★ | 핵심 역할 | 적용 대상 |
| :--- | ---: | :--- | :--- |
| `wshobson/agents` | 43,534 | Python·TS·K8s·백엔드·데이터 등 185+ 도메인별 플러그인·스킬 | 백엔드/DevOps 선택 발췌 |
| `expo/skills` | 4,402 | Expo / React Native 모바일 앱 공식 스킬 | 모바일 앱 프로젝트 |
| `cloudflare/skills` | 3,666 | Cloudflare Workers · D1 · R2 · KV · Edge 배포 | 서버리스/엣지 프로젝트 |
| `supabase/agent-skills` | 3,231 | **`supabase-postgres-best-practices`**(PostgreSQL 쿼리·인덱싱·풀링·RLS) | ⭐ PostgreSQL 쓰는 모든 백엔드 |

### 2-6. 🎨 이미지 · 다이어그램 · 슬라이드 제작 (`media` 프리셋)

| 리포지토리 / 도구 | GitHub ★ | 핵심 스킬 & 역할 | 적용 용도 |
| :--- | ---: | :--- | :--- |
| `JimLiu/baoyu-skills` | 28,389 | `baoyu-image-gen`, `baoyu-infographic`, `baoyu-diagram`, `baoyu-cover-image`, `baoyu-slide-deck`, `baoyu-article-illustrator`, `baoyu-comic`, `baoyu-compress-image` | 인포그래픽·블로그 커버·발표 슬라이드·다이어그램·이미지 최적화 |
| `anthropics/skills` | 207,589 | `canvas-design`, `algorithmic-art`, `slack-gif-creator`, `pptx`, `theme-factory` | 고품질 포스터/캔버스, 제너레이티브 아트, GIF, PPTX 덱 |
| `inference-sh/skills` / `fal-ai-community/skills` | 841 / 293 | FLUX 등 외부 이미지 생성 API 모델 호출 스킬 | 외부 모델 API로 대량/고해상도 에셋 생성 시 |
| **로컬/하네스 내장 기능** | 내장 | Antigravity `image-generator` (Nano Banana), Codex `imagegen` 시스템 스킬 | 별도 설치 없이 즉시 이미지 생성·편집 |

### 2-7. 🎬 동영상 · 모션그래픽 · 음성/오디오 제작 (`media` 프리셋)

| 리포지토리 / 도구 | GitHub ★ | 핵심 스킬 & 역할 | 적용 용도 |
| :--- | ---: | :--- | :--- |
| `remotion-dev/skills` | 9,235 | `remotion-best-practices`, `remotion-create`, `remotion-captions`, `remotion-elements`, `remotion-multimedia`, `remotion-render`, `remotion-saas`, `remotion-studio` | ⭐ **React 코드 기반 모션그래픽·제품 데모·자막·데이터 시각화 MP4 렌더링** |
| `OpenMontageInc/OpenMontage` | 87,303 | 12개 영상 프로덕션 파이프라인 + 100+ 도구 + 700+ 에이전트 스킬 | ⭐ **풀 에이전틱 영상 스튜디오**(대형/반복 영상 파이프라인 시 별도 클론) |
| `elevenlabs/skills` | 623 | ElevenLabs 공식 음성 합성(TTS)·더빙·효과음(SFX) 스킬 | 나레이션·보이스오버·효과음 타임라인 동기화 |
| `inference-sh/skills` | 841 | Veo, Kling, Runway 등 AI 영상 생성 API 통합 스킬 | 실사/시네마틱 생성형 비디오 클립 제작 시 |
| `backnotprop/pstack` (`ketchup-video`) | 7,078 | 작업 변경사항을 자막 포함 짧은 슬라이드 영상으로 자동 생성 | 마일스톤 결과 브리핑 영상 |

### 2-8. 공식 유틸리티 · 마케팅 · 리서치 · 카탈로그

| 리포지토리 | GitHub ★ | 핵심 역할 | 비고 |
| :--- | ---: | :--- | :--- |
| `anthropics/skills` | 207,589 | `pdf`, `docx`, `pptx`, `xlsx`, `doc-coauthoring`, `mcp-builder`, `skill-creator` | 문서 작업·커스텀 스킬/MCP 제작 |
| `vercel-labs/skills` (`find-skills`) | 43,463 | `npx skills` 공식 CLI + 에이전트 자율 스킬 검색 | ⭐ 필수 메타 스킬 |
| `openai/skills` | 29,536 | OpenAI Codex 공식 스킬 카탈로그 | Codex 워커 보조 |
| `coreyhaines31/marketingskills` | 66,036 | CRO, SEO, 카피라이팅, 애널리틱스, 그로스 | 서비스 런칭·마케팅 시 |
| `K-Dense-AI/scientific-agent-skills` | 60,424 | 과학·데이터·논문 리서치(177개 스킬) | 연구·데이터 분석 시 |
| `sickn33/agentic-awesome-skills` | 51,422 | 3,000+ 스킬 종합 디렉토리 | 탐색용 (통째 설치 금지) |
| `alirezarezvani/claude-skills` | 31,222 | 410+ 엔지니어링·PM·비즈니스 스킬팩 | 발췌용 (통째 설치 금지) |

---

## 3. 이미지·동영상 제작(`media`) 전용 Orca 오케스트레이션 흐름

코드를 넘어 **프로모션 영상, 설명 비디오, 슬라이드·인포그래픽 패키지**를 Orca 오케스트레이션으로 뽑을 때의 추천 모델·스킬 배치입니다.

```text
[Stage 1] 스토리보드 · 대본 · 컷 리스트 (기획)
  🧠 Gemini Pro/Neon (High) + /sharpen + /unslop
  └─▶ 산출물: docs/STORYBOARD.md (컷별 시간·자막·비주얼 프롬프트·오디오 큐)

                           │
                           ▼

[Stage 2] 자산 명세 & 타임라인 계약 (설계)
  🏛️ Claude Opus (High)
  └─▶ 산출물: docs/MEDIA_SPEC.md (해상도 16:9/9:16, FPS, 색상·폰트 토큰, 자산 파일명 계약)

                           │
        ┌──────────────────┼──────────────────┐  (Orca 병렬 Child Worktrees)
        ▼                  ▼                  ▼
  🎨 워커 1: 이미지/그래픽  🎙️ 워커 2: 음성/자막   🎬 워커 3: 영상 코드/씬
  • Gemini / 내장 이미지생성 • ElevenLabs / TTS   • Claude Sonnet + Remotion
  • baoyu-image-gen        • SRT/타이밍 추출     • remotion-create / captions
  • canvas-design          • 음량 정규화(-14LUFS) • 컷·트랜지션·모션 구현
        │                  │                  │
        └──────────────────┼──────────────────┘
                           ▼
[Stage 3] 렌더링 & 시각·오디오 교차 검증 (Gate)
  🔍 Gemini Pro/Neon (High — 멀티모달 시각 검수) + FFmpeg/Remotion 렌더 체크
  • 체크 항목: 프레임 누락, 자막 잘림/오타, 오디오-자막 싱크, 해상도·비율·음량 기준
  • ❌ FAIL -> 해당 자산/씬 워커에 send로 수정 루프
  • ✅ PASS -> 최종 MP4 / PNG / PPTX 산출물 패키징
```

---

## 4. `BOOTSTRAP.md` 연동 규칙 (스택 자동 추천)

AI가 `BOOTSTRAP.md` Step 1에서 대상 프로젝트를 정찰하면 아래 매핑으로 사용자에게 프리셋 설치를 제안합니다.

- **항상 기본 제안**: `core`
- **웹 프론트엔드(`package.json`에 React/Next/Vue/Tailwind 등) 감지 시**: `fullstack` 추가 제안
- **백엔드/MSA/PostgreSQL/Docker/Ops 감지 시**: `backend-msa` 추가 제안
- **영상·이미지·발표자료·마케팅 자산 제작 프로젝트(`remotion`, `ffmpeg`, 미디어 요청) 시**: `media` 추가 제안
