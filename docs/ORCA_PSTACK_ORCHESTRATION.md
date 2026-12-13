# Orca × pstack 멀티모델 오케스트레이션 아키텍처 가이드

> **목적**: Gemini · Claude(Opus 포함) · GPT(Codex 포함) 3사 모델을 **Orca 오케스트레이션** 계층 위에 배치하고, **pstack** 스킬셋을 충돌 없이 적재적소에 결합해 **기획 → 설계 → 하네스 구축 → 병렬 구현 → 교차 검증 → 하네스 진화** 파이프라인을 운영하는 실전 기준서입니다.

---

## 1. 핵심 설계 철학 (1분 요약)

멀티 에이전트 파이프라인이 실패하는 가장 흔한 이유는 두 가지입니다.
1. **외부 오케스트레이션과 내부 스킬 오케스트레이션이 충돌**한다 (워커가 또 서브에이전트를 폭주시켜 워크트리·토큰이 꼬임).
2. **구현한 모델이 자기 코드를 자기가 검증**한다 (같은 사각지대를 놓쳐 AI 슬롭 코드가 머지됨).

이를 해결하는 공식은 **3단 역할 분리**입니다.

| 레이어 | 담당 도구 | 책임 범위 |
| :--- | :--- | :--- |
| **매크로 오케스트레이션** (외부 뼈대) | **Orca Orchestration** | Run / Task DAG, Git Worktree(`current` → `new-child`) 격리, 병렬 실행(3~4개), 모델·지능(`--effort`) 배정, `ask`/`reply`/`send`, Decision Gate, 머지 |
| **마이크로 엔지니어링 규율** (내부 두뇌) | **pstack** (`backnotprop/pstack`) | AI 슬롭 방지, 요구사항 정교화, 아키텍처 계약, 실행 기반 검증(`verify-*`), 적대적 리뷰(`/interrogate`), 반복 실수 구조화(`/correct`) |
| **교차 모델 전략** (지능 배분) | **Claude · GPT/Codex · Gemini** | 앞단(설계)과 뒷단(검증)에 `High~XHigh` 집중 투자, 중간(병렬 구현)은 난이도별 차등 배치, **구현과 다른 회사 모델로 검증** |

---

## 2. 전체 아키텍처 & 흐름도 (그림)

### 그림 1. Orca 3-Tier 계층 구조 & 소통 창구

> 사용자는 **기획 AI**와 **코디네이터 AI** 두 창구와만 대화합니다. 워커와 검증 AI는 코디네이터 뒤에서 워크트리 단위로 자동 순환합니다.

```text
                                  👤 나 (오너 / 최종 의사결정)
                                  /                        \
        ① 요구사항·스펙 합의       /                          \       ② 하네스 구축 & 마일스톤 지시
        (기획/설계 승인)          /                            \      (계약 변경·큰 결정만 승인)
                                ▼                              ▼
                 ┌──────────────────────────    ┌──────────────────────────────
                 │ 🧠 기획 · 아키텍트 세션        │ 🎯 코디네이터 AI (Root)
                 │ • 기획: Gemini Pro/Neon High │ • 모델: Claude Opus (High)
                 │ • 설계: Claude Opus (XHigh)  │ • 위치: --worktree current
                 │ • 반론: GPT/Codex (XHigh)    │ • 역할: Task DAG, 워커 배분,
                 │ • pstack: /reframe /sharpen  │         ask/reply 조율, 머지
                 │   /architect /arena          │ • pstack: /ketchup /correct
                 │   /blast-radius              │
                 └──────────────────────────    └──────────────────────────────
                                │                   ▲         │              ▲
                                │ 진실의 원천 동결    │         │              │ 결과 보고 /
                                ▼                   │         │              │ Decision Gate
                 ┌──────────────────────────────────┴──       │              │
                 │ 📄 Repo 공유 계약 & 하네스                  │              │
                 │ • docs/PRD.md      (기능·수락기준)          │              │
                 │ • docs/ARCH.md     (모듈·API·DB 계약)       │              │
                 │ • docs/HARNESS.md  (규칙·완료기준 DoD)      │              │
                 │ • verify-* 스킬    (/create-verification)  │              │
                 └─────────────────────────────────────       │              │
                                                              │              │
                      ┌───────────────────────────────────────┴───┐          │
                      │ ③ Child Worktree 병렬 투입 (최대 3~4개)     │          │ ④ 교차 검증 게이트
                      │    orca orchestration worker-start        │          │    (다른 회사 모델!)
                      ▼                                           ▼          │
         ┌─────────────────────────────────        ┌─────────────────────────────────
         │ 🔨 구현 워커 풀 (--worktree new-child)   │ 🔍 검증 워커 풀 (Cross-Vendor)
         │                                         │
         │ • [Task 0 하네스] GPT/Codex (High)       │ • [단위 코드/보안/엣지케이스]
         │   └ /create-verification-skill          │   Claude 코드 -> GPT/Codex (XHigh)
         │ • [핵심 서버/동시성] GPT/Codex (High)    │   GPT 코드    -> Claude Opus (XHigh)
         │   └ feature/bug-fix playbook + /tdd     │   └ /interrogate (실행 증명만 채택)
         │ • [일반 API/로직] Claude Sonnet (Med~Hi) │   └ /no-comments (comment-sicko)
         │   └ feature/refactoring playbook        │
         │ • [UI/대규모 참조] Gemini Pro (Med~Hi)   │ • [마일스톤 통합/PRD 대조/E2E]
         │   └ visual-parity + Orca Browser        │   Gemini Pro/Neon (High)
         │ • [단순 CRUD/문서] Flash/Mini/Haiku(Low) │   └ 전체 Diff + PRD 대조 + E2E
         │                                         │
         │ ※ 제출 전 공통: verify-* + /unslop       │
         └─────────────────────────────────        └─────────────────────────────────
                      │                                           │
                      └────── worker_done (브랜치 + 실행 증거) ─────┤
                                                                  ▼
                                               ┌─────────────────────────────────
                                               │ 코디네이터 판정 (자동 DAG 연결 금지!)
                                               │ • ❌ FAIL -> 기존 워커에 `send`로 수정 루프
                                               │ • ✅ PASS -> main 병합 후 다음 Wave 출발
                                               └─────────────────────────────────
```

---

### 그림 2. End-to-End 6단계 파이프라인 (모델 · 지능 · pstack 매핑)

```mermaid
flowchart TD
    S0["Stage 0. 초기 설치 및 모델 세팅\nnpx skills add backnotprop/pstack | /setup-pstack"]
    S1["Stage 1. 기획 및 문제 정의 — Gemini Pro/Neon (High)\npstack: /reframe, /sharpen, /how, /why, /in-your-own-words\n산출물: docs/PRD.md"]
    S2["Stage 2. 아키텍처 설계 및 반론 — Opus + GPT/Codex + Gemini (XHigh)\npstack: /architect, /arena, /blast-radius, /statechart\n산출물: docs/ARCH.md, docs/HARNESS.md"]
    S3["Stage 3. Task 0 하네스 및 검증 스킬 구축 — Opus (High) -> GPT/Codex (High)\npstack: /create-verification-skill, /create-formal-verification-skill\n산출물: scripts/verify, verify-* 스킬"]
    S4["Stage 4. Orca Child Worktree 병렬 구현 (Wave당 3~4개)\n핵심: GPT/Codex (High) | 일반: Sonnet (Med~High) | UI: Gemini (Med~High) | 단순: Flash/Mini (Low)\npstack: task playbook + /tdd + /no-comments + /unslop"]
    S5["Stage 5. 교차 모델 검증 게이트\n단위: 구현과 다른 벤더 최상위 (High~XHigh) + /interrogate\n통합: Gemini Pro/Neon (High) + Orca Browser + verify-*"]
    G{"코디네이터 판정\nPASS / FAIL"}
    FIX["기존 구현 워커에 send로 수정 지시\n(2회 연속 실패 시 attack-the-premise 적용)"]
    MERGE["main 브랜치 병합 및 PR 정리\npstack: /technical-writing, opening-a-pr"]
    S6["Stage 6. 마일스톤 보고 및 하네스 자가 진화\npstack: /ketchup, /correct, /no-prose, /maintain-verification-skill, /reflect"]

    S0 --> S1
    S1 --> S2
    S2 --> S3
    S3 --> S4
    S4 --> S5
    S5 --> G
    G -- "FAIL (증명된 결함)" --> FIX
    FIX --> S5
    G -- "PASS" --> MERGE
    MERGE --> S6
    S6 -- "다음 마일스톤" --> S1
```

---

## 3. 모델명 & 지능 수준(`--effort`) 배치 매트릭스

### 3-1. 역할별 최적 모델 및 추론 강도

> **예산 투자 원칙**: `XHigh`는 **Stage 2(설계)**와 **Stage 5(교차 검증)**에만 집중하세요. 설계 계약이 튼튼하면 Stage 4 구현 워커는 `Medium`만 써도 속도와 품질이 모두 올라갑니다.

| 단계 / 역할 | 1순위 추천 모델 | 대안 모델 | 지능 수준 (`--effort`) | 선택 이유 |
| :--- | :--- | :--- | :--- | :--- |
| **기획 / 리서치 / 대형 코드 탐색** | **Gemini 플래그십** (Pro / Neon) | Claude Opus | `High` | 초장문 컨텍스트로 기존 코드·문서·요구사항을 한 번에 파악 |
| **아키텍처 설계 & 계약 동결** | **Claude Opus** (최신 플래그십) | GPT 플래그십 | `XHigh` | 모듈 경계·도메인 모델링·멀티워커 충돌 방지 설계에 최강 |
| **설계 레드팀 / 반론 (Arena)** | **GPT / Codex 플래그십** + **Gemini 플래그십** | 3사 교차 패널 | `XHigh` | 단일 모델의 낙관적 편향 제거, 동시성·보안 허점 사전 적출 |
| **코디네이터 (Orca 지휘)** | **Claude Opus** (중대형)<br>**Claude Sonnet** (소중형) | — | `High` | 장시간 오케스트레이션 문맥 유지, 도구 호출·지시 준수 안정성 우수 |
| **Task 0 (하네스·CI·Docker 구축)** | **GPT / Codex 플래그십** | Claude Opus | `High` | 환경·빌드·테스트 러너에 결함이 있으면 뒤의 전체 검증이 무력화됨 |
| **구현 워커 — 핵심 로직/동시성/보안** | **GPT / Codex 플래그십** | Claude Opus | `High` | 상태머신, 트랜잭션, 레이스 컨디션, 경계 조건 처리에 강함 |
| **구현 워커 — 일반 API/비즈니스 로직** | **Claude Sonnet** | GPT 플래그십 | `Medium` ~ `High` | 코딩 속도·코드 깔끔함·비용 균형이 가장 좋음 |
| **구현 워커 — UI/프론트/다수 파일 참조** | **Gemini 플래그십** (Pro / Neon) | Claude Sonnet | `Medium` ~ `High` | 다수 컴포넌트/스타일/스펙 동시 참조 및 시각·UX 구현 강점 |
| **구현 워커 — 단순 CRUD/타입/문서** | **Gemini Flash** / **GPT Mini** / **Claude Haiku** | — | `Low` ~ `Medium` | 단순 반복 작업의 비용과 대기 시간을 극적으로 단축 |
| **단위 검증 워커 (교차 리뷰)** | **구현과 다른 벤더 최상위**<br>(Claude 구현 → GPT/Codex 검증)<br>(GPT 구현 → Claude Opus 검증) | 3사 `/interrogate` 패널 | `High` ~ `XHigh` | 같은 벤더 모델은 같은 사각지대를 공유하므로 교차 검증이 필수 |
| **마일스톤 통합 & E2E 검증** | **Gemini 플래그십** (+ Orca Browser) | Claude Opus | `High` | 전체 `PRD` + `ARCH` + 통합 Diff를 한 번에 대조하고 실제 UI 흐름 확인 |

### 3-2. 교차 모델 검증(Cross-Vendor) 페어링 규칙

`pstack`의 `/setup-pstack`도 **동일 벤더가 자기 벤더의 결과물을 판정하지 못하도록** 교차 심사 풀(`arena cross-judge pool`)을 분리합니다. Orca에서도 동일한 원칙을 적용합니다.

| 구현 워커 벤더 | 단위 검증 워커 벤더 | 비고 |
| :--- | :--- | :--- |
| **Anthropic** (Claude Opus / Sonnet / Haiku) | **OpenAI** (GPT / Codex `High~XHigh`) | 로직·동시성·보안·테스트 빈틈 정밀 검증 |
| **OpenAI** (GPT / Codex / Mini) | **Anthropic** (Claude Opus `High~XHigh`) | 아키텍처 정합성·과잉 추상화·가독성·계약 위반 검증 |
| **Google** (Gemini Pro / Neon / Flash) | **Anthropic** (Opus) 또는 **OpenAI** (Codex) | 상태 관리·타입 안전성·엣지케이스 검증 |
| **전체 병합 후 마일스톤 통합** | **Google** (Gemini Pro/Neon `High`) | 전체 PRD + 전체 Diff 일괄 스펙 대조 + E2E 확인 |

> **참고 (`pstack` 최신 기본 패널 구성)**: `backnotprop/pstack`의 `/setup-pstack` 기본값은 `claude-opus-5-5-*`, `claude-fable-5-2-*`, `gemini-4-neon-xhigh` 등을 조합한 멀티모델 패널과 예산 티어(`large=xhigh`, `medium=high`, `small=medium`)를 지원합니다. 보유한 실제 모델 슬러그는 `/setup-pstack` 실행 시 자동 감지되어 `~/.claude/rules/pstack-models.md` 또는 `~/.agents/pstack-models.md`에 기록됩니다.

---

## 4. `pstack`을 Orca에서 충돌 없이 쓰는 법 (교통정리)

`pstack`은 본래 단일 세션(Cursor 등) 안에서 **라우터(`/poteto-mode`) + 22개 플레이북 + 36개 스킬 + 24개 원칙**으로 동작하도록 설계되었습니다. 따라서 **Orca 오케스트레이션과 기능이 겹치는 스킬을 그대로 켜면 이중 오케스트레이션 충돌**이 발생합니다.

아래 3색 분류표대로 교통정리하는 것이 핵심입니다.

### 🟢 1) 그대로 적극 활용 (Orca와 시너지 200%)

| 분류 | pstack 스킬 / 원칙 | 적용 위치 | 역할 |
| :--- | :--- | :--- | :--- |
| **기획·탐색** | `/reframe`, `/sharpen`, `/in-your-own-words`, `/how`, `/why`, `/recall`, `/teach` | Stage 1 (기획 AI) | 모호한 아이디어를 정확한 엔지니어링 언어로 변환, 기존 코드의 맥락·의도 파악 |
| **설계·분석** | `/architect`, `/blast-radius`, `/statechart` | Stage 2 (아키텍트) | 함수·모듈 경계와 타입을 먼저 고정, 변경 파급력 실증, 복잡한 상태머신 시각화 |
| **하네스 구축** | `/create-verification-skill`, `/create-formal-verification-skill` | Stage 3 (Task 0) | 프로젝트 전용 실행 검증 스킬(`verify-*`)과 정형 검증(TLA+/속성 검증) 자동 생성 |
| **구현 규율** | `feature`, `bug-fix`, `refactoring`, `perf-issue`, `hillclimb`, `visual-parity` 플레이북 + `/tdd` | Stage 4 (구현 워커) | 작업 유형별 엄격한 실행 절차 강제 (재현 먼저 → 최소 수정 → 실행 증거) |
| **품질·증거** | `/unslop`, `/no-comments`, `/benchmark-checklist`, `/show-me-your-work`, `/technical-writing` | Stage 4~5 (워커/검증) | AI 말투·군더더기 코드·불필요 주석 제거, 성능 수치 검증, TSV 의사결정 로그 기록 |
| **적대적 검증** | `/interrogate` | Stage 5 (검증 워커) | Diff를 깨뜨릴 시도를 하고 **실제 실행으로 증명된 결함만** 채택 (추측성 리뷰 제거) |
| **운영·진화** | `/ketchup`, `/correct`, `/no-prose`, `/maintain-verification-skill`, `/reflect` | Stage 6 (코디네이터) | 자리 비운 사이 변경점 브리핑, 반복 실수의 린트/타입/CI 승격, 비대한 규칙 문서 다이어트 |
| **핵심 원칙** | `laziness-protocol`, `foundational-thinking`, `attack-the-premise`, `subtract-before-you-add`, `boundary-discipline`, `type-system-discipline`, `prove-it-works`, `test-behavior-not-implementation`, `encode-lessons-in-structure` | 전 단계 | 각 워커가 지킬 구체적 엔지니어링 판단 기준 |

### 🟡 2) Orca 방식으로 래핑해서 활용

| pstack 요소 | 그대로 쓰면 생기는 문제 | Orca 맞춤 적용법 |
| :--- | :--- | :--- |
| **`/arena`** (설계 경쟁) | 단일 에이전트 내부 subagent로만 돌면 벤더 교차·워크트리 격리가 약함 | Stage 2에서 **코디네이터가 Orca로 2~3사 모델 워커를 병렬 투입**해 각자 설계안을 쓰고, 교차 심사 모델이 장점만 통합 |
| **`/poteto-mode`** | 코디네이터나 워커에서 무작정 켜면 자체 `swarm`/`autopilot`을 호출할 수 있음 | **단일 작업(소규모 1트랙)**에서만 마스터 라우터로 사용. **Orca 멀티워커**에서는 `/poteto-mode` 대신 **특정 플레이북 1개 + 필요한 스킬만 명시** |
| **`worker.md`** | "사람에게 질문하는 도구를 절대 쓰지 마라"고 규정 → Orca의 `ask`와 충돌 가능 | 워커 킥오프에 *"되돌릴 수 있는 구현 판단은 스스로 결정하고 보고하되, `ARCH.md` 계약 변경이나 범위 충돌만 `orca orchestration ask`로 코디네이터에게 질문하라"*로 명시적 오버라이드 |

### 🔴 3) Orca 멀티워커 내부에서 사용 금지 (Orca가 대체)

| 금지할 pstack 스킬/플레이북 | 이유 | Orca 대체 수단 |
| :--- | :--- | :--- |
| **`/swarm`** | Orca 워커 안에서 또 워커 팬아웃을 일으켜 동시 실행 수·비용·충돌 통제 불가 | 코디네이터의 `orca orchestration worker-start` 병렬 그룹(Wave당 3~4개) |
| **`autopilot-full` / `autopilot-stack` / `autonomous-run`** | Orca의 Run/Task DAG 및 검증 게이트 제어권과 충돌 | Orca Run + Task DAG + 코디네이터 게이트 루프 |
| **`worktree-cleanup`** | Orca가 관리하는 워크트리 메타데이터와 어긋날 수 있음 | `orca worktree` CLI 명령으로 정리 |

---

## 5. 단계별 `pstack` 활용 시나리오 & 실전 프롬프트

### Stage 0. 초기 설치 및 모델 라우팅 세팅 (최초 1회)

사용 중인 에이전트 CLI에 `pstack`을 설치하고 모델 매핑을 고정합니다.

```bash
# Claude Code / Codex / OpenCode / Antigravity 공통 설치
npx skills add backnotprop/pstack

# Antigravity 플러그인 방식 설치 시 (/pstack:<name> 형태로 호출)
agy plugin install https://github.com/backnotprop/pstack
```

설치 후 아무 메인 세션에서 실행:
> `/setup-pstack`
> "내가 보유한 Claude(Opus/Sonnet/Haiku), GPT/Codex, Gemini 모델 기준으로 예산은 `large(xhigh)` 또는 `medium(high)`로 세팅해줘. 리뷰/심사 패널(`arena runners`, `interrogate reviewers`)은 반드시 3사가 골고루 들어가게 구성해줘."

---

### Stage 1. 기획 & 요구사항 정교화

- **대화 대상**: 🧠 **기획 AI — Gemini Pro/Neon (`High`)**
- **투입 pstack 스킬**:
  - 신규 프로젝트(아이디어가 막연할 때): `/reframe` → `/sharpen` → `/in-your-own-words`
  - 기존 프로젝트(예: `dis`에 새 기능 추가): `/how`, `/why`, `/recall` → `/sharpen`
- **실전 프롬프트**:
  > "아직 코드는 짜지 마.
  > 1. 기존 프로젝트라면 `/how`와 `/why` 관점으로 관련 모듈과 과거 설계 의도를 먼저 파악해.
  > 2. 내가 만들고 싶은 기능은 [목표 설명]이야. 요구사항이 모호하면 `/reframe`과 `/sharpen` 방식으로 핵심 결정사항 5~7개를 질문해서 범위를 확정해줘.
  > 3. 합의가 끝나면 `/in-your-own-words`로 목표를 한 번 되짚고, `docs/PRD.md`에 마일스톤과 실행 가능한 수락 기준(Acceptance Criteria)을 작성해."
- **완료 조건 (Exit Gate)**: `docs/PRD.md`에 모호한 표현 없이 마일스톤별 수락 기준 확정.

---

### Stage 2. 아키텍처 설계 & 멀티모델 반론 (계약 동결)

- **대화 대상**: 🏛️ **아키텍트 — Claude Opus (`XHigh`)** + **GPT/Codex (`XHigh`)** + **Gemini (`XHigh`)**
- **투입 pstack 스킬**: `/architect`, `/arena`(Orca 멀티모델), `/blast-radius`, `/statechart`(동시성/상태머신 있을 때)
- **핵심 원칙**: `foundational-thinking`, `model-the-domain`, `boundary-discipline`, `type-system-discipline`
- **실전 프롬프트 1 (설계안 작성 — Opus `XHigh`)**:
  > "`docs/PRD.md`를 읽고 `/architect` 방식으로 설계해줘.
  > 여러 Orca 워커가 `new-child` 워크트리에서 파일 충돌 없이 병렬 개발할 수 있도록 모듈 경계, 핵심 데이터 구조(타입), DB 스키마, API/메시지 계약을 `docs/ARCH.md`에 작성해.
  > 기존 코드에 얹는 변경이라면 `/blast-radius`로 영향 범위를 실증하고, 워커와 검증 AI가 지킬 완료 기준(DoD)과 수정 금지 영역을 `docs/HARNESS.md`에 정리해."
- **실전 프롬프트 2 (멀티모델 반론 — Orca 워커로 GPT/Codex `XHigh` 투입)**:
  > "방금 작성한 `docs/PRD.md`, `docs/ARCH.md`, `docs/HARNESS.md`를 **GPT/Codex (`XHigh`) 워커**로 리뷰시켜. 병렬 개발 시 충돌 지점, 동시성/보안 허점, 모호한 계약을 치명도 순으로 찾아오고, 설계 대안이 갈리는 핵심 지점은 `/arena` 방식으로 비교한 뒤 문서를 동결해줘."
- **완료 조건 (Exit Gate)**: `docs/ARCH.md`, `docs/HARNESS.md` 확정 (이후 워커가 임의 변경 불가).

---

### Stage 3. 하네스 & 검증 파이프라인 구축 (Task 0)

- **대화 대상**: 🎯 **코디네이터 — Claude Opus (`High`)** → 🔨 인프라 워커 **GPT/Codex (`High`)**
- **투입 pstack 스킬**:
  - `/create-verification-skill` (가장 중요! 앱을 실제로 구동·검증하는 프로젝트 로컬 `verify-*` 스킬 생성)
  - `/create-formal-verification-skill` (결제·모의투자 청산·실시간 채팅 읽음 처리 등 테스트만으로 못 잡는 동시성 불변식이 있을 때)
- **핵심 원칙**: `build-the-lever`, `encode-lessons-in-structure`, `make-operations-idempotent`
- **실전 프롬프트**:
  > "`docs/` 문서를 기준으로 Orca Run을 시작해. 기능 코드는 아직 짜지 말고 **Task 0 (하네스 구축)**만 먼저 실행해줘.
  > 1. GPT/Codex(`High`) 워커로 초기 환경, 린터, 테스트 러너, 단일 검증 스크립트(`scripts/verify`)를 세팅하고, `/create-verification-skill`을 실행해 프로젝트 전용 검증 스킬을 만들어줘.
  > 2. 끝나면 **Claude Sonnet(`High`) 검증 워커**로 빈 상태 빌드와 `scripts/verify` 및 `verify-*` 스킬이 실제 통과하는지 증명한 뒤 보고해."
- **완료 조건 (Exit Gate)**: 모든 워커와 검증 AI가 동일하게 돌릴 수 있는 `scripts/verify` + `verify-*` 스킬이 실제 통과.

---

### Stage 4. 병렬 구현 (Child Worktree Wave 실행)

- **대화 대상**: 🎯 **코디네이터 — Claude Opus (`High`)** → 🔨 워커 풀 (Wave당 3~4개 병렬)
- **투입 pstack 스킬 (워커 킥오프에 작업별 1세트만 주입)**:
  - 신규 기능: `feature` playbook + `/tdd` + `foundational-thinking`
  - 버그 수정: `bug-fix` playbook + `/tdd` + `fix-root-causes` (+ 2회 연속 실패 시 `attack-the-premise`)
  - 리팩터링: `refactoring` playbook + `subtract-before-you-add` + `laziness-protocol` + `minimize-reader-load`
  - 성능 최적화: `perf-issue` 또는 `hillclimb` playbook + `/benchmark-checklist`
  - UI 정합성: `visual-parity` playbook + Orca 내장 브라우저
  - 장기·무인 실행: `/show-me-your-work` (의사결정 TSV 기록)
  - 제출 직전 공통: `prove-it-works` + `/no-comments` + `/unslop`
- **실전 프롬프트 (코디네이터에게)**:
  > "하네스 통과 확인했어. 이제 `docs/PRD.md` 마일스톤 1을 **Task DAG**로 분해해서 표로 먼저 보여줘.
  > 승인하면 아래 규칙으로 실행해:
  > - 독립 태스크는 `--worktree new-child`로 격리해 **Wave당 최대 3~4개 병렬 실행**
  > - 모델 배치: `[핵심/동시성=GPT/Codex High, 일반 기능=Claude Sonnet Medium~High, UI=Gemini Pro Medium~High, 단순 반복=Flash/Mini Low]`
  > - **중요(충돌 방지)**: 워커 내부에서 `/swarm`이나 `autopilot-*`을 쓰지 말고, 각 태스크에 맞는 **pstack 플레이북 1개 + `/tdd` + `verify-*` 실행 증거**만 강제해.
  > - 워커의 `ask`는 `docs/` 기준으로 네가 `reply`하고, `ARCH.md` 계약 변경이나 범위 충돌만 나한테 에스컬레이션해."

---

### Stage 5. 교차 모델 검증 & 테스트 게이트

- **대화 대상**: 🎯 코디네이터가 자동 실행 (🔍 **구현과 다른 벤더 최상위 모델 `High~XHigh`** + 통합 **Gemini Pro/Neon `High`**)
- **투입 pstack 스킬**:
  - 단위 검증: `/interrogate` (diff를 깨뜨리는 재현 테스트 중심 리뷰) + `/no-comments` (`comment-sicko`) + `/benchmark-checklist` (성능 수치 포함 시)
  - PR/문서 정제: `/technical-writing` + `opening-a-pr` + `/unslop`
  - 통합 검증: 프로젝트 로컬 `verify-*` 스킬 + Orca 내장 브라우저 E2E
- **코디네이터 검증 루프 규칙 (프롬프트에 고정)**:
  > "구현 워커가 `worker_done`을 보내도 **절대 바로 병합하지 말고** 아래 게이트를 실행해:
  > 1. **교차 모델 `/interrogate`**: 구현 벤더와 다른 회사 최상위 모델(`High~XHigh`)을 검증 워커로 띄워 `scripts/verify` 실행 + `/interrogate` 리뷰를 돌려. **추측성 지적은 무시하고, 실행·테스트로 증명된 결함이나 계약 위반만 FAIL로 판정**해.
  > 2. **비자동 게이트 분기**: 검증 Task가 정상 종료되어도 보고서에 FAIL이 있으면 다음 의존 태스크를 시작하지 마. 실패 원인을 정리해 기존 구현 워커에게 `send`로 수정을 지시해. **같은 원인으로 2회 실패하면 `attack-the-premise` 원칙으로 전제부터 재검증**시켜.
  > 3. **통합 검증**: 마일스톤의 모든 태스크가 PASS 후 병합되면, **Gemini Pro/Neon(`High`)** 워커로 전체 PRD 대비 누락 검사와 `verify-*` E2E(필요 시 Orca 브라우저)를 수행하고 리포트를 보고해."

---

### Stage 6. 마일스톤 검수 & 하네스 자가 진화 (Post-Milestone)

- **대화 대상**: 🎯 **코디네이터** ↔ 👤 **나 (사용자)**
- **투입 pstack 스킬**:
  - `/ketchup` — 오래 돌려둔 뒤 돌아왔을 때 "무엇이 바뀌었고, 내가 결정할 항목이 무엇인지" 한 번에 파악
  - `/correct` — 이번 마일스톤에서 에이전트들이 반복한 실수를 채굴해 **문서 경고문이 아니라 타입·린트·CI·검증 스크립트로 승격** (`encode-lessons-in-structure`)
  - `/no-prose` — `AGENTS.md` / `HARNESS.md` / `docs/`에 쌓인 죽은 지시문을 정기적으로 다이어트해 컨텍스트 오염 방지
  - `/maintain-verification-skill` — 앱 기능이 바뀐 만큼 `verify-*` 스킬 동기화
  - `/reflect` — 특히 잘 풀렸거나 오래 걸린 작업의 레시피를 재사용 스킬로 저장
- **실전 프롬프트 (마일스톤 완료 후)**:
  > "1. 먼저 `/ketchup` 형식으로 이번 마일스톤 변경점과 내가 결정해야 할 항목을 요약해줘.
  > 2. 내가 승인한 뒤, 이번 Run에서 반복된 검증 실패 패턴을 `/correct`로 분석해서 린트·테스트·CI에 인코딩할 항목을 제안해.
  > 3. 앱 기능이 바뀌었으니 `/maintain-verification-skill`로 검증 스킬을 최신화하고, 규칙 문서가 불어났으면 `/no-prose`로 정리해줘."

---

## 6. 실전 적용 예시: `som141/dis` 프로젝트에 얹는다면?

`som141/dis`(Java 21 Spring Boot 3개 앱 + 공용 모듈 2개 + Node 22 Maple Portal + Ops/Observability, 순수 코드 약 2.1만 줄 / 테스트 6.2천 줄 / 문서 7.7천 줄)는 경계가 이미 완벽하게 나뉘어 있어 이 구조를 바로 적용하기에 최적입니다.

### 6-1. `dis` 전용 2트랙 운영 기준

| 작업 유형 | 예시 | 운영 방식 |
| :--- | :--- | :--- |
| **Track A: 소규모 단일 영역 작업** | 명령어 문구 수정, 단일 앱 내 작은 버그 수정 | **단일 에이전트 + `/poteto-mode`** (오케스트레이션 오버헤드 생략) + 필요 시 다른 벤더 `/interrogate` 1회 |
| **Track B: 중·대규모 / 횡단 작업** | Gateway + Stock + Ops + Docs 동시 변경, Maple Portal 대형 기능, 보안/관측성 개편 | **Orca 오케스트레이션 + 단계별 `pstack` 핀포인트 적용** |

### 6-2. `dis`에 `pstack`을 붙일 때 가장 효과가 큰 5가지 포인트

1. **Task 0 — `/create-verification-skill`로 분산 검증 통합**
   - 현재 흩어진 4개 검증 경로(`gradlew :apps:gateway-app:test`, `npm --prefix apps/maple-portal test`, `node --test ops/security/config.test.mjs`, `node ops/maple-db/check-doc-links.mjs`)를 하나의 프로젝트 로컬 `verify-dis` 스킬로 묶어 모든 워커가 일관되게 실행.
2. **테스트 사각지대 보강 — `/tdd` + `bug-fix`/`feature` 플레이북**
   - 현재 테스트가 0줄인 `apps/audio-node-app`과 `modules/stock-core`를 수정하기 전, 선행 태스크로 `/tdd` 기반 회귀 테스트를 먼저 구축.
3. **고위험 도메인 — `/create-formal-verification-skill` + `/statechart`**
   - `apps/stock-node-app`의 레버리지·청산·시즌 정산 트랜잭션과 RabbitMQ 재시도/DLQ 흐름에 상태머신 시각화(`/statechart`) 및 정형 속성 검증 적용.
4. **보안·운영 경계 — GPT/Codex (`XHigh`) + `/interrogate` + `/blast-radius`**
   - `ops/`(Nginx edge, Docker Compose, 보안 preflight, DB 마이그레이션) 변경 시 `/blast-radius`로 영향 범위를 실증하고, 반드시 구현과 다른 벤더 최상위 모델로 `/interrogate` 통과 후 병합.
5. **방대한 문서 유지 — `/no-prose` + `/technical-writing` + `check-doc-links.mjs`**
   - `docs/`(약 7,700줄)와 코드가 어긋나지 않도록 통합 검증 단계에서 Gemini Pro(`High`)가 코드 Diff와 문서를 대조하고, 주기적으로 `/no-prose`로 중복 문서를 정리.

---

## 7. 빠른 시작 체크리스트

- [ ] `npx skills add backnotprop/pstack` (또는 Antigravity: `agy plugin install https://github.com/backnotprop/pstack`) 설치
- [ ] `/setup-pstack` 실행해 보유한 3사 모델(Claude / GPT·Codex / Gemini)과 예산 티어(`large` 또는 `medium`) 등록
- [ ] 프로젝트 루트에 기준 문서 3종(`docs/PRD.md`, `docs/ARCH.md`, `docs/HARNESS.md`) 준비
- [ ] Task 0에서 `/create-verification-skill`로 프로젝트 로컬 검증 스킬 생성 및 통과 확인
- [ ] Orca 코디네이터 지시문에 **3대 안전장치** 명시:
  1. Wave당 병렬 워커 **최대 3~4개** 제한
  2. 워커 내부에서 **`/swarm` · `autopilot-*` 금지** (Orca와 이중 오케스트레이션 차단)
  3. 구현과 **다른 벤더 최상위 모델의 `/interrogate` PASS 전 병합 금지**

---

## 8. 관련 문서 & 즉시 실행 템플릿

- AI 즉시 실행 부트스트랩 지시서: [BOOTSTRAP.md](../BOOTSTRAP.md)
- 실행 루프 · 실패 처리(F1~F8) · 서킷 브레이커: [HARNESS_LOOP_AND_FAILURES.md](./HARNESS_LOOP_AND_FAILURES.md)
- 3사 모델 & 지능 수준 라우팅 가이드: [MODEL_ROUTING.md](./MODEL_ROUTING.md)
- 분야별 인기 스킬 & 4대 프리셋 (`core` · `fullstack` · `backend-msa` · `media`): [SKILL_STACK.md](./SKILL_STACK.md)
- 역할별 킥오프 프롬프트 킷: [01-planner.md](../templates/prompts/01-planner.md) · [02-architect.md](../templates/prompts/02-architect.md) · [03-coordinator.md](../templates/prompts/03-coordinator.md) · [04-worker-kickoff.md](../templates/prompts/04-worker-kickoff.md) · [05-verifier-kickoff.md](../templates/prompts/05-verifier-kickoff.md)

