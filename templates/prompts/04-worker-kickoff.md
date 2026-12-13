# Stage 4 킥오프 — 구현 워커 (Child Worktree Worker)

> 코디네이터가 `orca orchestration worker-start --spec-file <file>`로 전달할 워커 프롬프트 템플릿입니다.
> `pstack`의 `worker.md` 규칙을 Orca의 `ask`/`reply` 및 파일 소유권 규칙으로 명시적 오버라이드합니다.

---

## 프롬프트 본문

```text
[Goal]
{{TASK_GOAL_ONE_LINE}}

[Orca & Harness Rules — Overrides]
- 먼저 `AGENTS.md`, `docs/ARCH.md`, `docs/HARNESS.md`를 읽어라.
- (pstack worker.md가 설치된 경우) 해당 규칙을 따르되, 아래 3가지는 본 킥오프가 명시적으로 오버라이드한다:
  1. **이중 오케스트레이션 금지**: `/swarm`, `autopilot-full`, `autopilot-stack`, `autonomous-run`, `worktree-cleanup`을 절대 호출하지 마라.
  2. **질문(`ask`) 프로토콜**: 되돌릴 수 있는 구현 선택은 `docs/` 기준으로 스스로 결정하고 보고에 근거를 남겨라. 단, `docs/ARCH.md` 계약 변경, 허용 경로 외 파일 수정 필요, 요구사항 모순, 되돌릴 수 없는 위험 작업이 발생하면 임의 수정하지 말고 즉시 `orca orchestration ask`로 코디네이터에게 질문한 뒤 턴을 종료하라.
  3. **파일 소유권 잠금**: 아래 `[Allowed Paths]` 밖의 파일은 수정하지 마라.

[Task Spec]
- **Task ID**: {{TASK_ID}} (Wave {{WAVE_NO}}, Attempt {{ATTEMPT}}/3)
- **Target AC**: {{TARGET_AC_IDS}}
- **Allowed Paths (편집 가능)**: {{ALLOWED_PATHS}}
- **Forbidden Paths (수정 금지)**: {{FORBIDDEN_PATHS}}
- **Deliverable**: {{DELIVERABLE_DESC}}
- **Prior Failure Context (재시도 시에만 기재)**:
  {{PRIOR_FAILURE_OR_NONE}}
  (Attempt 2 이상이라면 `attack-the-premise` 원칙을 적용해 이전 가설을 먼저 글로 쓰고 직접 반증한 뒤 수정하라.)

[pstack Execution Discipline]
- 적용 플레이북 (1개만): `{{PLAYBOOK_NAME}}` (예: `feature` | `bug-fix` | `refactoring` | `perf-issue` | `visual-parity`)
- 핵심 원칙: `laziness-protocol`, `foundational-thinking`, `prove-it-works`, `test-behavior-not-implementation`
- 구현 전: 변경 동작을 증명할 테스트를 `/tdd` 방식으로 먼저 작성하라.
- 제출 직전:
  1. `/no-comments` 기준으로 불필요·중복 주석을 정리하라.
  2. `/unslop` 기준으로 불필요한 추상화·데드 코드·군더더기 문구를 제거하라.
  3. `{{VERIFY_CMD}}` (및 프로젝트 `verify-*` 스킬이 있다면 해당 검증)을 **직접 실행해 EXIT 0**을 확인하라.

[Required worker_done Evidence]
작업 종료 시 `worker_done` 보고에 반드시 아래 5가지를 포함하라:
1. 변경 파일 목록과 핵심 변경 요약 (5줄 이내)
2. `docs/ARCH.md` 계약 준수 여부 및 스스로 내린 구현 결정과 근거
3. 실행한 검증 명령어, 종료 코드, 핵심 출력 발췌 (거짓·생략 금지)
4. 적용한 pstack 원칙과 그로 인해 바뀐 구체적 결정
5. 남은 리스크 또는 코디네이터가 알아야 할 베이스라인 이슈 (있으면 1줄)
```
