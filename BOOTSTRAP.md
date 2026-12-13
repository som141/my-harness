# BOOTSTRAP.md — AI 즉시 실행 부트스트랩 프로토콜

> **이 파일의 독자는 AI 에이전트(코디네이터)입니다.**
> 사용자가 Orca 세션에서 이 리포지토리(`my-harness`)를 가리키며 "오케스트레이션 하네스 구축해줘"라고 지시하면, 아래 **Step 0 ~ Step 6**을 순서대로 실행합니다. 설명만 늘어놓지 말고 실제 프로젝트 파일을 스캐폴딩하고 검증 통과까지 완료한 뒤 보고하세요.

---

## Step 0. 필수 기준 문서 로드

실행 전 반드시 이 저장소의 핵심 규칙 4편을 먼저 읽습니다.
1. [docs/ORCA_PSTACK_ORCHESTRATION.md](./docs/ORCA_PSTACK_ORCHESTRATION.md) — 3-Tier 계층, Stage 0~6 흐름, `pstack` 충돌 방지 규칙
2. [docs/HARNESS_LOOP_AND_FAILURES.md](./docs/HARNESS_LOOP_AND_FAILURES.md) — 상태 머신, 실패 분류(F1~F8), 2회 실패 `attack-the-premise`, 3회 서킷 브레이커, 에스컬레이션·복구 프로토콜
3. [docs/MODEL_ROUTING.md](./docs/MODEL_ROUTING.md) — Claude / GPT·Codex / Gemini 모델 및 `--effort` 배치표, 교차 벤더 페어링
4. [docs/SKILL_STACK.md](./docs/SKILL_STACK.md) — 분야별 인기 스킬 카탈로그 및 4대 추천 프리셋 (`core`, `fullstack`, `backend-msa`, `media`)

Orca CLI 환경이라면 `orca skills get orchestration`도 1회 확인해 현재 설치된 Orca 바이너리의 정확한 플래그를 맞춥니다.

---

## Step 1. 대상 프로젝트 자동 정찰 (Read-Only Reconnaissance)

현재 작업 디렉토리(타깃 프로젝트)를 조사해 아래 6가지를 파악합니다.

1. **프로젝트 유형 판별**:
   - **Greenfield (신규/빈 저장소)**: 소스 코드가 거의 없음 → Stage 1(`PRD.md`) 인터뷰부터 시작
   - **Brownfield (기존 코드베이스)**: 기존 앱/모듈/테스트 존재 → `pstack`의 `/how`, `/why` 관점으로 경계·테스트·문서 현황 파악
2. **언어 / 빌드 / 런타임 스택**: Java(Gradle/Maven), Node/TS(npm/pnpm), Python, Go, Rust, Docker Compose 등
3. **기존 실행 경계(모듈/앱) 목록**: 병렬 워커(`--worktree new-child`)로 나눌 수 있는 독립 디렉토리 식별
4. **기존 테스트 & 검증 명령어**: 린트, 타입체크, 단위/통합 테스트, 보안/문서 링크 체크
5. **테스트 사각지대 및 고위험 영역**: 테스트가 0개인 모듈, 동시성/결제/인증/인프라(`ops/`) 영역 식별
6. **2트랙 적합성 판단**:
   - 현재 요청이 단일 모듈 내 소규모 수정이면 **Track A(단일 에이전트 + `/poteto-mode`)**를 권고하고 과잉 오케스트레이션을 피합니다.
   - 중·대규모 개발/횡단 작업이면 **Track B(Orca 오케스트레이션)**로 아래 Step 2~6을 진행합니다.

---

## Step 2. 로컬 도구 & `pstack` 환경 점검

1. **pstack 및 분야별 스킬 프리셋 확인**: `~/.agents/skills`, `~/.claude/skills`, `~/.codex/skills`, `~/.gemini/config/skills` 등에 `poteto-mode`, `interrogate`, `create-verification-skill` 등이 있는지 확인합니다.
   - 미설치이거나 프로젝트 스택에 맞는 추가 프리셋이 필요하면 [docs/SKILL_STACK.md](./docs/SKILL_STACK.md) 기준으로 적합한 프리셋을 1줄 제안합니다:
     - 기본 코어: `core` (`pstack` + 보안 + 문서/메타)
     - 웹/앱 풀스택: `fullstack`
     - 백엔드/MSA/PG: `backend-msa`
     - 이미지·동영상·슬라이드 제작: `media` (`baoyu-skills` + `remotion-dev/skills` + `anthropics/skills` 캔버스/PPTX/GIF)
   - 설치 스크립트: Windows `.\scripts\install-skills.ps1 -Preset core,<stack> -DryRun`, Unix `./scripts/install-skills.sh --dry-run core <stack>` (또는 Antigravity 플러그인 `agy plugin install https://github.com/backnotprop/pstack`)
2. **모델 설정 파일 확인**: `~/.claude/rules/pstack-models.md` 또는 `~/.agents/pstack-models.md` 존재 여부 확인. 없으면 `/setup-pstack` 실행을 안내하고, Orca 워커 배정은 [docs/MODEL_ROUTING.md](./docs/MODEL_ROUTING.md) 기준으로 구성합니다.
3. **OS 및 셸 확인**: Windows(PowerShell)이면 `verify.ps1`, Linux/macOS/WSL이면 `verify.sh`를 기본 검증 게이트로 선택합니다 (크로스 플랫폼이면 둘 다 생성).

---

## Step 3. 하네스 파일 스캐폴딩 (Task 0 준비)

`templates/` 아래의 템플릿을 대상 프로젝트의 실제 스택과 명령어로 치환해 생성합니다. **이미 존재하는 프로젝트 문서가 있으면 덮어쓰지 말고 병합(merge)하거나 누락된 섹션만 보강**합니다.

| 생성 대상 (타깃 프로젝트 경로) | 원본 템플릿 | 치환해야 할 핵심 항목 |
| :--- | :--- | :--- |
| `AGENTS.md` | `templates/AGENTS.md.tmpl` | 프로젝트 이름, 모듈 경계, 금지 영역, `scripts/verify` 경로, Orca × pstack 충돌 금지 규칙 |
| `docs/HARNESS.md` | `templates/HARNESS.md.tmpl` | 실제 린트/타입/테스트/빌드 명령, DoD, 실패 루프 상수(`MAX_RETRIES=3`), Wave 상한(`MAX_PARALLEL=4`) |
| `docs/RUN_STATE.md` | `templates/RUN_STATE.md.tmpl` | 현재 Stage, 활성 Run ID, Task DAG 상태표, 실패·결정 로그 초기화 |
| `scripts/verify.ps1` 및/또는 `scripts/verify.sh` | `templates/scripts/verify.*.tmpl` | 대상 프로젝트의 실제 fast/full 검증 커맨드 삽입 (빈 스텁 상태로 두지 말 것!) |
| `docs/PRD.md` (신규 시) | `templates/PRD.md.tmpl` | Stage 1 기획 인터뷰 완료 후 작성 |
| `docs/ARCH.md` (신규/대규모 시) | `templates/ARCH.md.tmpl` | Stage 2 아키텍처 설계, **파일 소유권 맵**, API/DB 계약 동결 |
| `.harness/prompts/*.md` (선택) | `templates/prompts/*.md` | 프로젝트 맞춤 변수(`{{PROJECT_NAME}}` 등)를 채워 코디네이터/워커가 즉시 참조 |

---

## Step 4. Task 0 실행 — 검증 스킬 생성 및 하네스 자가 검증

기능 코드를 단 한 줄도 작성하기 전에 **Task 0 (하네스 검증 통과)**를 먼저 완료합니다.

1. **`scripts/verify` 실실행**: 실제 프로젝트에서 `scripts/verify` (fast 모드 및 가능하면 full 모드)를 실행해 **종료 코드 0**과 로그 출력을 확인합니다.
   - 기존 테스트가 깨져 있는 Brownfield 프로젝트라면, 깨진 기존 테스트를 `docs/RUN_STATE.md`의 **Baseline Known Issues**에 1줄로 기록하고 새로 추가되는 코드가 베이스라인보다 악화되지 않도록 기준선을 고정합니다.
2. **프로젝트 로컬 검증 스킬 생성**: `pstack`이 설치돼 있고 프로젝트에 앱 실행 검증 스킬(`verify-*`)이 없다면 `/create-verification-skill`을 실행해 프로젝트 전용 검증 스킬을 생성합니다.
3. **고위험 도메인(선택)**: 동시성·상태머신·거래/청산 등 테스트만으로 검증하기 어려운 불변식이 있으면 `/create-formal-verification-skill` 도입 여부를 사용자에게 1회 제안합니다.

---

## Step 5. 코디네이터 운영 프로토콜 가동 규칙

Task 0가 PASS되면 코디네이터는 [templates/prompts/03-coordinator.md](./templates/prompts/03-coordinator.md)와 [docs/HARNESS_LOOP_AND_FAILURES.md](./docs/HARNESS_LOOP_AND_FAILURES.md)에 따라 동작합니다.

- **승인 게이트 1 (Task DAG 승인)**: 워커를 띄우기 전, 마일스톤을 의존성 그래프(Task DAG) + 파일 소유권 맵 + 모델/지능 배정표로 정리해 사용자에게 먼저 보여줍니다.
- **Wave 실행**: 승인 후 독립 태스크를 `--worktree new-child`로 격리해 **Wave당 최대 3~4개** 병렬 실행합니다. 각 워커 킥오프는 [templates/prompts/04-worker-kickoff.md](./templates/prompts/04-worker-kickoff.md)를 사용합니다.
- **교차 검증 게이트**: 워커가 `worker_done`을 보내면 즉시 병합하지 않고 [templates/prompts/05-verifier-kickoff.md](./templates/prompts/05-verifier-kickoff.md)를 사용해 **구현과 다른 벤더 최상위 모델(`High~XHigh`)**로 `/interrogate` 검증을 돌립니다.
- **실패 루프**:
  - 1회 FAIL → 증명된 결함 근거와 함께 기존 워커에 `send`
  - 2회 연속 FAIL → `attack-the-premise` + 프레시 워커 + 1단계 모델/지능 승격
  - 3회 FAIL → 서킷 브레이커 발동 → `RUN_STATE.md` 기록 후 사용자 Decision Gate 에스컬레이션
- **마일스톤 종료**: 전체 병합 후 **Gemini Pro/Neon (`High`)** 통합 E2E 검증 → `/ketchup` 보고 → `/correct`, `/no-prose`, `/maintain-verification-skill`로 하네스 진화.

---

## Step 6. 부트스트랩 완료 보고 포맷

Step 1~4 완료 후 사용자에게 아래 형식으로 간결하게 보고하고 다음 단계(Stage 1 기획 시작 또는 Task DAG 승인)를 묻습니다.

```markdown
## 하네스 부트스트랩 완료 보고
- **프로젝트 유형**: Greenfield / Brownfield (<감지된 스택>)
- **권장 트랙**: Track B (Orca 오케스트레이션)
- **생성/갱신 파일**: `AGENTS.md`, `docs/HARNESS.md`, `docs/RUN_STATE.md`, `scripts/verify.*`
- **Task 0 검증 결과**: PASS / Baseline 이슈 (<실행 명령과 결과 요약>)
- **테스트 사각지대 / 위험 경계**: <식별된 항목>
- **다음 액션**: [ ] Stage 1 기획(`PRD.md`) 시작 / [ ] Stage 2 계약(`ARCH.md`) 작성 / [ ] 마일스톤 Task DAG 승인
```
