# my-harness

> **Orca × pstack × 3사 멀티모델(Claude · GPT/Codex · Gemini)** 오케스트레이션 하네스 부트스트랩 킷.
>
> Orca 내부에서 AI에게 이 리포지토리(또는 `BOOTSTRAP.md`)를 보여주기만 하면, **기획 → 설계 → Task 0 하네스 구축 → 병렬 구현 → 교차 검증 → 실패 복구 루프 → 하네스 진화**까지 즉시 세팅하고 가동할 수 있습니다.

---

## AI에게 바로 시키는 법 (1줄 호출)

Orca에서 작업할 프로젝트(신규 또는 기존 레포)를 연 뒤, 코디네이터 AI에게 아래 문장을 그대로 던지세요.

```text
https://github.com/som141/my-harness 의 BOOTSTRAP.md를 읽고, 현재 프로젝트에 Orca × pstack 오케스트레이션 하네스를 구축해줘.
```

- **신규 프로젝트**라면: AI가 Stage 1(`PRD.md`) → Stage 2(`ARCH.md`, `HARNESS.md`) → Stage 3(Task 0 검증 환경) 순으로 대화하며 세팅합니다.
- **기존 프로젝트**라면: AI가 코드베이스·빌드·테스트를 자동 정찰한 뒤, 기존 검증 명령어를 묶어 하네스(`AGENTS.md`, `docs/HARNESS.md`, `scripts/verify`, `verify-*` 스킬)를 즉시 붙입니다.

---

## 저장소 구조 (AI & 사람 공용 지도)

```text
my-harness/
├── README.md                          # 진입점 & 전체 지도 (이 파일)
├── BOOTSTRAP.md                       # ⭐ AI 즉시 실행 부트스트랩 지시서 (Step 1~6)
├── docs/
│   ├── ORCA_PSTACK_ORCHESTRATION.md   # 전체 아키텍처, 흐름 그림(ASCII/Mermaid), pstack 교통정리
│   ├── HARNESS_LOOP_AND_FAILURES.md   # ⭐ 실행 루프 상태 머신, 실패 분류(F1~F8), 서킷 브레이커, 복구 정책
│   ├── MODEL_ROUTING.md               # 3사 모델 × 지능 수준(--effort) × 교차 검증 페어링 & pstack-models.md
│   └── SKILL_STACK.md                 # ⭐ 분야별 인기 스킬 카탈로그 & 4대 프리셋(core/fullstack/backend-msa/media)
├── templates/                         # 대상 프로젝트에 복사·치환해서 꽂는 실행 템플릿
│   ├── AGENTS.md.tmpl                 # 프로젝트 에이전트 헌법 (Orca + pstack 충돌 방지 내장)
│   ├── PRD.md.tmpl                    # 기획·수락 기준(AC) 명세서
│   ├── ARCH.md.tmpl                   # 모듈 경계·파일 소유권 맵·API/DB 계약서
│   ├── HARNESS.md.tmpl                # 완료 기준(DoD)·검증 명령·실패 루프 상수
│   ├── RUN_STATE.md.tmpl              # Wave/Task/실패 이력 상태판 (세션 복구용)
│   ├── prompts/
│   │   ├── 01-planner.md              # Stage 1 기획 AI 킥오프
│   │   ├── 02-architect.md            # Stage 2 설계 & 멀티모델 반론 킥오프
│   │   ├── 03-coordinator.md          # Stage 3~6 코디네이터 마스터 프롬프트
│   │   ├── 04-worker-kickoff.md       # Stage 4 구현 워커 킥오프
│   │   └── 05-verifier-kickoff.md     # Stage 5 교차 검증 워커 킥오프 (/interrogate)
│   └── scripts/
│       ├── verify.ps1.tmpl            # Windows(PowerShell) 단일 통합 검증 게이트
│       └── verify.sh.tmpl             # Linux/macOS/WSL 단일 통합 검증 게이트
└── scripts/
    ├── check-harness-kit.ps1          # my-harness 킷 자체 무결성 검사 스크립트
    ├── install-skills.ps1             # 추천 스킬 프리셋 원클릭 설치 (Windows PowerShell)
    └── install-skills.sh              # 추천 스킬 프리셋 원클릭 설치 (Linux/macOS/WSL)
```

---

## 핵심 설계 원칙 5가지

1. **매크로는 Orca, 마이크로는 pstack**: 워크트리(`current` → `new-child`), Task DAG, Wave 병렬(3~4개), 머지 제어는 **Orca**가 전담합니다. 워커 내부에서는 `pstack`의 `/swarm`·`autopilot-*`을 금지하고, 작업별 플레이북·`/tdd`·`/interrogate`·`/unslop`·`/correct`만 핀포인트로 주입합니다.
2. **앞단(설계)과 뒷단(검증)에 `XHigh` 집중**: `ARCH.md` 계약과 교차 검증에 최상위 추론을 쓰고, 중간 병렬 구현은 난이도별(`High` / `Medium` / `Low`)로 차등 배치합니다.
3. **교차 벤더 검증(Cross-Vendor Gate)**: 구현한 회사와 **다른 회사 최상위 모델**이 `/interrogate`로 검증합니다. 추측성 지적은 무시하고 **실행으로 증명된 결함만 FAIL** 처리합니다.
4. **비자동 게이트 & 서킷 브레이커**: 검증 워커 보고서를 코디네이터가 읽고 PASS일 때만 병합합니다. 같은 게이트에서 **2회 연속 실패하면 `attack-the-premise` + 모델 승격**, **3회 실패 시 서킷 브레이커를 걸고 사용자 Decision Gate로 에스컬레이션**합니다.
5. **자기진화 하네스**: 마일스톤마다 `/ketchup`으로 요약받고, `/correct`로 반복 실수를 린트·타입·CI에 인코딩하며, `/no-prose`로 규칙 문서 비대화를 막습니다.

---

## 작업 크기별 2트랙 운영 기준

| 구분 | 적용 기준 | 운영 방식 |
| :--- | :--- | :--- |
| **Track A (단일 에이전트)** | 단일 앱/모듈 내 소규모 버그 수정, 문구 변경, 30분 컷 작업 | 단일 세션 + `/poteto-mode` + 필요 시 타 벤더 `/interrogate` 1회 |
| **Track B (Orca 오케스트레이션)** | 2개 이상 모듈/경계 동시 변경, 신규 마일스톤, 인프라·문서 횡단 작업 | 본 저장소의 `BOOTSTRAP.md` 전체 파이프라인 가동 |

---

## 문서 바로가기

- AI 부트스트랩 실행 프로토콜: [BOOTSTRAP.md](./BOOTSTRAP.md)
- 전체 오케스트레이션 아키텍처 & 그림: [docs/ORCA_PSTACK_ORCHESTRATION.md](./docs/ORCA_PSTACK_ORCHESTRATION.md)
- 루프·실패 처리·서킷 브레이커·복구 설계: [docs/HARNESS_LOOP_AND_FAILURES.md](./docs/HARNESS_LOOP_AND_FAILURES.md)
- 3사 모델 & 지능 수준 라우팅 가이드: [docs/MODEL_ROUTING.md](./docs/MODEL_ROUTING.md)
- 분야별 인기 스킬 & 4대 프리셋 (`core` · `fullstack` · `backend-msa` · `media`): [docs/SKILL_STACK.md](./docs/SKILL_STACK.md)
