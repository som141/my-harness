# 3사 모델 & 지능 수준(`--effort`) 라우팅 가이드

> Claude(Opus 포함) · GPT/Codex(전 모델) · Gemini(전 모델)를 보유한 환경에서 **비용·속도·품질 최적점**을 만드는 모델 배정표와 `pstack-models.md` 설정 가이드입니다.

---

## 1. 핵심 배분 법칙

1. **U자형 추론 예산 배분**: 앞단(**설계 `XHigh`**)과 뒷단(**교차 검증 `High~XHigh`**)에 최고 지능을 집중하고, 중간(**병렬 구현**)은 태스크 복잡도에 맞춰 `Low / Medium / High`로 분산합니다.
2. **교차 벤더 검증 (Cross-Vendor Gate)**: 구현한 벤더와 동일한 벤더는 단위 검증에서 제외합니다.
3. **2회 실패 시 단계적 승격 (Escalation Ladder)**: 처음부터 모든 워커에 `XHigh`를 쓰지 말고, 2회 연속 FAIL 시에만 한 단계 상위 모델·추론으로 승격합니다.

---

## 2. 역할별 모델 & 지능 수준 매트릭스

| 단계 / 역할 | 추천 모델 (티어) | 지능 수준 (`--effort`) | 2회 실패 시 승격 대상 | 강점 |
| :--- | :--- | :---: | :--- | :--- |
| **Stage 1. 기획 / 대형 코드 조사** | **Gemini 플래그십** (Pro / Neon) | `High` | Claude Opus (`High`) | 초대형 컨텍스트, 레포 전체·문서·UX 탐색 |
| **Stage 2. 아키텍처 설계** | **Claude Opus** (플래그십) | `XHigh` | — (최상위) | 모듈 경계, 도메인 모델링, 충돌 없는 분할 |
| **Stage 2. 설계 반론 / Arena** | **GPT/Codex 플래그십** + **Gemini 플래그십** | `XHigh` | — (최상위) | 동시성·보안 허점 적출, 다관점 비교 |
| **Stage 3~6. 코디네이터** | **Claude Opus** (중대형)<br>**Claude Sonnet** (소중형) | `High` | Claude Opus (`XHigh`) | 긴 오케스트레이션 상태·도구 호출 안정성 |
| **Stage 3. Task 0 하네스/CI** | **GPT/Codex 플래그십** | `High` | Claude Opus (`XHigh`) | Docker·테스트 러너·검증 스크립트 정확성 |
| **Stage 4. 워커 — 핵심 로직/동시성/보안** | **GPT/Codex 플래그십** | `High` | GPT/Codex (`XHigh`) 또는 Opus (`XHigh`) | 트랜잭션, 상태머신, 경계 조건, 보안 |
| **Stage 4. 워커 — 일반 API/비즈니스** | **Claude Sonnet** | `Medium` ~ `High` | Claude Opus (`High`) 또는 Codex (`High`) | 속도·품질·비용 균형 최상 |
| **Stage 4. 워커 — UI/프론트/다파일 참조** | **Gemini 플래그십** (Pro / Neon) | `Medium` ~ `High` | Gemini (`XHigh`) 또는 Opus (`High`) | 다수 컴포넌트/스타일/스펙 동시 참조 |
| **Stage 4. 워커 — 단순 CRUD/타입/문서** | **Gemini Flash** / **GPT Mini** / **Claude Haiku** | `Low` ~ `Medium` | Claude Sonnet (`Medium`) | 초고속·저비용 반복 작업 |
| **Stage 5. 단위 교차 검증 (`/interrogate`)** | **구현과 다른 벤더 최상위**<br>• Claude 코드 → **GPT/Codex**<br>• GPT 코드 → **Claude Opus**<br>• Gemini 코드 → **Codex** 또는 **Opus** | `High` ~ `XHigh` | 3사 `/interrogate` 패널 | 동일 모델의 사각지대 제거, 실행 기반 버그 헌팅 |
| **Stage 5. 마일스톤 통합 & E2E** | **Gemini 플래그십** (+ Orca Browser) | `High` | Gemini (`XHigh`) | 전체 PRD + 전체 Diff 일괄 정합성 대조 |

---

## 3. 교차 벤더 매트릭스 (허용/금지표)

| 구현 워커 벤더 | Anthropic (Claude) 검증 | OpenAI (GPT/Codex) 검증 | Google (Gemini) 검증 |
| :--- | :---: | :---: | :---: |
| **Anthropic** (Opus/Sonnet/Haiku) | ❌ 금지 (동일 벤더) | ✅ **1순위** (`High~XHigh`) | ✅ 통합/스펙 대조 (`High`) |
| **OpenAI** (GPT/Codex/Mini) | ✅ **1순위** (`High~XHigh`) | ❌ 금지 (동일 벤더) | ✅ 통합/스펙 대조 (`High`) |
| **Google** (Gemini Pro/Neon/Flash) | ✅ **1순위** (`High~XHigh`) | ✅ **1순위** (`High~XHigh`) | ❌ 단위 검증 금지 (통합 E2E만) |

---

## 4. `pstack-models.md` 설정 가이드 (`/setup-pstack`)

`pstack`은 환경별 설정 파일에서 역할별 모델 슬러그를 읽습니다.
- **Claude Code**: `~/.claude/rules/pstack-models.md` (세션 시작 시 자동 로드)
- **Cursor**: `~/.cursor/rules/pstack-models.mdc` (`alwaysApply: true`)
- **Codex / Antigravity / Pi / OpenCode**: `~/.agents/pstack-models.md`

> **주의**: 실제 모델 슬러그는 환경·계정에 따라 다르므로, 손으로 가짜 슬러그를 적지 말고 반드시 **`/setup-pstack`**을 실행해 감지된 실제 슬러그만 기록하세요.

### 권장 예산 티어별 운영 기준

| 예산 티어 (`# budget`) | 적용 상황 | 특징 |
| :--- | :--- | :--- |
| **`large (xhigh)`** | 신규 핵심 아키텍처, 결제/보안/동시성 고위험 프로젝트 | 설계·검증·복잡 디버깅 최대 추론 투입 |
| **`medium (high)`** | 일상적인 기능 개발, 중형 모노레포(예: `dis`) 유지보수 | 비용 대비 품질 균형 최적 (기본 권장) |
| **`small (medium)`** | 빠른 프로토타이핑, 단순 UI/CRUD 작업 | 속도 우선, 실패 시에만 수동 승격 |

### `pstack-models.md` 설정 형태 예시 (슬러그는 `/setup-pstack`으로 자동 치환)

```markdown
# pstack model configuration (generated via /setup-pstack)
# defaults: 3
# budget: medium (high)
feature, refactoring: <detected-claude-sonnet-or-opus-high>
bug-fix: <detected-gpt-codex-or-opus-high>
perf-issue: <detected-gpt-codex-high>
hillclimb: <detected-gpt-codex-high>
judgment and prose: <detected-claude-opus-high>
arena runners: <detected-claude-opus-high>, <detected-gpt-codex-high>, <detected-gemini-pro-or-neon-high>
arena cross-judge pool: <detected-claude-opus-high>, <detected-gpt-codex-high>, <detected-gemini-pro-or-neon-high>
swarm workers: <detected-claude-sonnet-medium>
interrogate reviewers: <detected-claude-opus-high>, <detected-gpt-codex-high>, <detected-gemini-pro-or-neon-high>
```

> **Orca 병행 시 주의**: `swarm workers`는 단일 트랙(Track A)에서 `pstack`을 직접 쓸 때만 사용됩니다. Track B(Orca 오케스트레이션)에서는 코디네이터가 `orca orchestration worker-start --agent <agent> --model <model> --effort <effort>`로 직접 워커를 배정합니다.
