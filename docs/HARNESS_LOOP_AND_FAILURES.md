# 하네스 실행 루프 · 실패 처리 · 복구 아키텍처

> 멀티 에이전트 오케스트레이션이 실전에서 무너지는 지점은 "잘 될 때(Happy Path)"가 아니라 **실패·충돌·거짓 경보·무한 루프·세션 끊김**이 발생할 때입니다.
> 이 문서는 코디네이터 AI가 예외 없이 따라야 할 **상태 머신, 실패 분류(F1~F8), 서킷 브레이커, 복구 절차, 가드레일**을 정의합니다.

---

## 1. 전체 실행 루프 상태 머신 (State Machine)

```mermaid
stateDiagram-v2
    [*] --> RECON: BOOTSTRAP.md 로드
    RECON --> STAGE1_PLAN: Greenfield / 신규 기능
    RECON --> STAGE2_DESIGN: 기존 스펙 존재
    STAGE1_PLAN --> STAGE2_DESIGN: PRD.md 합의 완료
    STAGE2_DESIGN --> CONTRACT_FREEZE: Arena 반론 + ARCH/HARNESS 승인
    CONTRACT_FREEZE --> TASK0_BOOTSTRAP: 하네스/검증 환경 구축
    TASK0_BOOTSTRAP --> DAG_APPROVAL: scripts/verify + verify-* PASS
    TASK0_BOOTSTRAP --> BLOCKED_HUMAN: 환경 구축 불가 (Decision Gate)

    DAG_APPROVAL --> WAVE_DISPATCH: 사용자 DAG/소유권 승인
    WAVE_DISPATCH --> IMPLEMENTING: Child Worktree 병렬 실행 (최대 3~4개)
    IMPLEMENTING --> ASK_HANDLING: 워커 ask 수신
    ASK_HANDLING --> IMPLEMENTING: 코디네이터 reply (docs 기준)
    ASK_HANDLING --> CONTRACT_AMEND: ARCH 계약 변경 필요 -> 사용자 승인
    CONTRACT_AMEND --> WAVE_DISPATCH: 계약 v+1 갱신 후 재정렬

    IMPLEMENTING --> CROSS_VERIFY: worker_done 수신
    CROSS_VERIFY --> VERIFY_JUDGE: 타 벤더 최상위 모델 /interrogate 완료
    VERIFY_JUDGE --> RETRY_1: FAIL (1회차 - 증명된 결함)
    RETRY_1 --> CROSS_VERIFY: 기존 워커 send 수정 완료
    VERIFY_JUDGE --> RETRY_2_PREMISE: FAIL (2회차 - 동일 게이트)
    RETRY_2_PREMISE --> CROSS_VERIFY: attack-the-premise + Fresh 워커 + 모델 승격
    VERIFY_JUDGE --> CIRCUIT_BREAKER: FAIL (3회차 - 상한 도달)
    CIRCUIT_BREAKER --> BLOCKED_HUMAN: 3회 가설/로그 + 선택지 보고

    VERIFY_JUDGE --> MERGE_GATE: PASS (증거 검증 완료)
    MERGE_GATE --> POST_MERGE_CHECK: main 병합 + 통합 scripts/verify
    POST_MERGE_CHECK --> INTEGRATION_FIX: 병합 충돌/통합 회귀
    INTEGRATION_FIX --> POST_MERGE_CHECK: 전용 수정 워커 완료
    POST_MERGE_CHECK --> WAVE_DISPATCH: 다음 Wave 남음
    POST_MERGE_CHECK --> MILESTONE_E2E: 모든 Wave 완료

    MILESTONE_E2E --> EVOLVE: Gemini Pro 통합 E2E + PRD 대조 PASS
    MILESTONE_E2E --> INTEGRATION_FIX: E2E 누락/결함 발견
    EVOLVE --> [*]: /ketchup 보고 + /correct + /no-prose + /maintain-verification-skill
```

---

## 2. 루프 운영 핵심 불변식 (Invariants)

코디네이터는 아래 6가지 불변식을 어떤 상황에서도 위반하지 않습니다.

1. **비자동 검증 게이트 (No Auto-Unblock)**:
   - Orca에서 검증 워커가 "버그 발견(FAIL)" 리포트를 제출하고 정상 종료해도 Task 상태는 `succeeded`입니다.
   - 따라서 후속 개발 Task를 검증 Task에 DAG 자동 의존성으로 연결하지 않습니다. **코디네이터가 검증 리포트를 직접 읽고 `VERDICT: PASS`일 때만 병합 및 다음 Wave를 출발**시킵니다.
2. **증거 없는 판정 금지 (`prove-it-works`)**:
   - 구현 워커는 반드시 `scripts/verify` 실행 명령·종료 코드·핵심 출력이 담긴 증거를 제출해야 합니다. "컴파일됨", "아마 통과할 것"은 완료로 인정하지 않습니다.
   - 검증 워커 역시 `/interrogate` 규칙에 따라 **재현 명령·실패 테스트·계약 위반 라인으로 증명된 결함만 FAIL 사유**로 올립니다.
3. **파일 소유권 잠금 (File Ownership Lock)**:
   - 같은 Wave 안에서 병렬 실행되는 워커들은 `ARCH.md`의 파일 소유권 맵상 **서로 겹치는 파일을 편집할 수 없습니다**. 공용 타입·공용 설정 변경은 반드시 선행 단독 Wave(Wave 0)에서 먼저 머지합니다.
4. **이중 오케스트레이션 금지**:
   - 구현/검증 워커 내부에서는 `pstack`의 `/swarm`, `autopilot-full`, `autopilot-stack`, `autonomous-run`, `worktree-cleanup` 실행을 금지합니다.
5. **상태 영속화 (`docs/RUN_STATE.md`)**:
   - Wave 시작, 워커 완료, FAIL 재시도, 병합, Decision Gate마다 `docs/RUN_STATE.md`를 갱신합니다. 세션이 재시작되거나 컨텍스트가 압축되어도 `RUN_STATE.md`와 git 브랜치만으로 즉시 복구할 수 있어야 합니다.
6. **최소 에스컬레이션 (`never-block-on-the-human` + Orca Gate 균형)**:
   - 되돌릴 수 있는 구현 디테일은 `docs/` 기준으로 코디네이터가 즉시 `reply`합니다.
   - 사용자에게 묻는 것은 오직 4가지뿐입니다: ① `PRD.md`/`ARCH.md` 계약 변경, ② 3회 실패 서킷 브레이커, ③ 되돌릴 수 없는 위험 작업(배포·데이터 삭제·강제 푸시·외부 전송), ④ 복구 불가한 워커 유실(`unverifiable`).

---

## 3. 실패 분류 체계 (Failure Taxonomy: F1 ~ F8) 및 자동 복구 프로토콜

| 코드 | 실패 유형 | 감지 신호 | 자동 복구 액션 | 에스컬레이션 조건 |
| :--- | :--- | :--- | :--- | :--- |
| **F1** | **단순 구현/테스트 실패 (1회차)** | 검증 워커 `VERDICT: FAIL` (증명된 결함, `attempt == 1`) | 실패 증거(명령·에러·계약 위반 위치)만 압축해 **기존 구현 워커에 `send`**로 최소 수정 지시 | 2회차 진입 시 F2로 승격 |
| **F2** | **동일 게이트 2회 연속 실패 (가설 오류)** | 같은 태스크/원인으로 `attempt == 2` FAIL | ① **`attack-the-premise` 발동**: 현재 전제를 글로 적고 먼저 반증<br>② **Fresh Worker 원칙**: 오염된 기존 컨텍스트 대신 새 워커에 `원래 스펙 + 1·2회 실패 요약 + 현재 브랜치` 전달<br>③ **모델/지능 승격**: `Low→Medium`, `Medium→High`, `Sonnet→Opus/Codex(High)` | 3회차 진입 시 F3 발동 |
| **F3** | **3회 실패 (서킷 브레이커)** | `attempt >= 3` FAIL 또는 비용/시간 예산 초과 | **즉시 루프 정지**, 태스크 상태를 `BLOCKED`로 표시. 3회 시도 요약 + 실패 증거 + 선택지(설계 변경 / 스코프 축소 / 수동 개입) 작성 | **즉시 사용자 Decision Gate** |
| **F4** | **계약(`ARCH.md`) 충돌 / 모호성** | 워커가 `ask`로 API/DB/타입 충돌 보고 또는 검증 워커가 계약 자체 결함 발견 | 코디네이터가 `docs/` 기준 확인. 해석 가능하면 `reply`. 계약 변경이 필요하면 **영향 받는 Wave 일시 중지** + `/blast-radius` 영향 분석 | **계약 수정 전 사용자 승인 필수** |
| **F5** | **검증 거짓 경보 (False Positive / Nitpick)** | 검증 워커가 FAIL을 줬으나 재현 명령·실패 테스트·명세 위반 근거가 없음 (스타일 취향·추측) | 코디네이터가 검증 리포트 감사 → 근거 없는 항목 기각(Disregard). 증명된 결함이 0건이면 **PASS로 오버라이드**하고 사유를 `RUN_STATE.md`에 기록 | 판단 애매한 보안/데이터 손실 우려만 사용자 확인 |
| **F6** | **머지 충돌 / 통합 후 회귀** | 개별 Child Worktree는 PASS였으나 `main` 병합 시 conflict 또는 병합 후 `scripts/verify` FAIL | 병합 커밋 롤백(또는 통합 브랜치 격리). 충돌 파일 + 양쪽 의도를 묶어 **전용 통합 수정 워커(`High`)** 투입 후 재검증 | 2회 통합 실패 시 사용자 에스컬레이션 |
| **F7** | **워커 비정상 종료 / 타임아웃 / 유실** | Orca `escalation` (`exited` / `lost` / `timeout`) | • **`exited` 확인 시**: `worker-read`와 워크트리 `git status`/`git diff` 회수 → **Fresh Worker**로 이어받기(최대 2회)<br>• **`lost` / `unverifiable` 시**: **절대 중복 워커 시작 금지!** `worker-show` 확인 후 생존 불명 상태 보고 | `unverifiable` 또는 2회 연속 크래시 시 사용자 보고 |
| **F8** | **플레이키 테스트 / 외부 환경 장애** | 코드 변경 없이 재실행 시 성공/실패 번복, Docker/네트워크/외부 API 5xx 장애 | 동일 커밋에서 1회 재실행해 결정성 판별. 비결정적/환경 문제로 확인되면 구현 워커 재작업 금지 → **환경/테스트 격리 이슈**로 분리 기록 | 외부 시크릿·인프라 장애 시 사용자 보고 |

---

## 4. 표준화된 검증 리포트 & 판정 스키마

코디네이터가 모호한 자연어 리뷰에 휘둘리지 않도록, **검증 워커(Stage 5)는 반드시 아래 구조로 결론을 반환**합니다.

```markdown
## VERIFICATION REPORT
- **Task ID**: T-03
- **Target Branch / Worktree**: child-chat-ws
- **Verifier Model**: <모델명 / effort> (Cross-Vendor 확인: 구현=<벤더A>, 검증=<벤더B>)
- **Verify Command**: `scripts/verify --scope <module>` -> EXIT 0 / EXIT 1
- **VERDICT**: PASS | FAIL

### Proven Findings (실행·계약 근거가 증명된 항목만 기재)
1. **[BLOCKER | MAJOR]** `path/to/file:42`
   - **증거(Repro)**: `<실행 명령 및 실제 에러 출력 5줄 이내>`
   - **위반 기준**: `docs/ARCH.md #3.2` 또는 `docs/PRD.md AC-4`
   - **최소 수정 방향**: <구체적 1~2줄>

### Non-Blocking Notes (PASS를 막지 않는 참고 사항)
- (없음 또는 1줄 메모)
```

### 코디네이터 판정 공식
- `Proven Findings` 중 **`BLOCKER` 또는 `MAJOR`가 1건 이상**이고 **실행/계약 증거가 유효**할 때만 → `FAIL` (F1/F2/F3 루프 진입)
- `Proven Findings`가 0건이거나 증거 없는 취향 지적뿐이면 → `PASS` (F5 규칙 적용 후 `MERGE_GATE` 진입)

---

## 5. 루프 예산 & 안전장치 상수 (기본값)

대상 프로젝트의 `docs/HARNESS.md`에서 프로젝트 특성에 맞게 조정할 수 있습니다.

| 상수명 | 기본값 | 설명 |
| :--- | :---: | :--- |
| `MAX_PARALLEL_WORKERS` | `3` (상한 `4`) | Wave당 동시 실행 Child Worktree 워커 수 |
| `MAX_TASK_RETRIES` | `3` | 태스크당 FAIL 재시도 상한 (2회차 `attack-the-premise` + 모델 승격, 3회차 서킷 브레이커) |
| `MAX_CRASH_RETRIES` | `2` | `exited` 확인된 워커 크래시 자동 재시작 상한 |
| `MAX_MERGE_FIX_RETRIES` | `2` | 병합 후 통합 회귀 수정 시도 상한 |
| `VERIFY_TIMEOUT_SEC` | `300` | `scripts/verify` 단일 실행 타임아웃 (초) |
| `ESCALATE_ON_CONTRACT_CHANGE` | `true` | `ARCH.md` 인터페이스·DB 스키마 변경 시 사용자 승인 필수 |
| `REQUIRE_CROSS_VENDOR_VERIFY` | `true` | 구현 벤더와 다른 벤더 최상위 모델 검증 강제 |

---

## 6. 세션 중단 · 재개 프로토콜 (`pause-safely` / `session-pickup`)

장시간 오케스트레이션 도중 세션을 멈추거나 서버가 재시작될 때 작업을 잃지 않는 절차입니다.

1. **안전 중단 시**:
   - 실행 중인 워커가 있으면 무리하게 종료하지 말고 현재 단계 완료를 기다리거나, 명시적 중단 요청 시 워크트리별 WIP 커밋(`wip(<task>): pause checkpoint`)을 남깁니다.
   - `docs/RUN_STATE.md`에 각 Task 상태(`DONE`, `IN_VERIFY`, `WIP`, `BLOCKED`, `PENDING`), 브랜치명, 마지막 검증 로그 경로를 기록합니다.
2. **재개 시**:
   - 코디네이터가 `docs/RUN_STATE.md`, `orca orchestration worker-list`, `orca worktree ps`를 먼저 읽어 이미 완료된 작업을 재실행하지 않고 중단 지점(Wave/Task)부터 이어갑니다.
   - 자리를 비웠던 사용자에게는 `pstack`의 `/ketchup` 형식으로 **"바뀐 점 + 지금 결정이 필요한 항목"**을 먼저 브리핑합니다.

---

## 7. 마일스톤 후 자기진화 루프 (Self-Improving Harness)

같은 실패가 다음 마일스톤에서 반복되지 않도록 **실패 데이터를 하네스 규칙으로 환원**합니다.

1. **`/correct` 실행**: `docs/RUN_STATE.md`의 실패 이력(F1~F8)을 스캔해 반복된 실수 클래스를 추출하고, **문서 잔소리가 아니라 가장 강한 구조적 방어선** 순으로 인코딩합니다 (`encode-lessons-in-structure`):
   - 1순위: 아키텍처·타입 시스템(컴파일 타임 차단)
   - 2순위: 린트·CI·`scripts/verify` 체크 추가
   - 3순위: 자동 회귀 테스트 추가
   - 최후순위: `AGENTS.md` / `HARNESS.md` 1줄 규칙 추가
2. **`/maintain-verification-skill` 실행**: 새로 추가된 기능/경로를 `verify-*` 스킬에 반영합니다.
3. **`/no-prose` 실행**: 이미 린트·테스트로 강제된 중복 설명이나 죽은 지시문을 `AGENTS.md`/`HARNESS.md`에서 삭제해 컨텍스트 오염을 방지합니다.
