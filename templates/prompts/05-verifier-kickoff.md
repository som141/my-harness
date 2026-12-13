# Stage 5 킥오프 — 교차 모델 검증 워커 (Cross-Vendor Verifier)

> **필수 모델 조건**: 구현 워커와 **다른 벤더**의 최상위 모델 (`High` ~ `XHigh`)
> • Anthropic 구현 → OpenAI (GPT/Codex `High~XHigh`) 검증
> • OpenAI 구현 → Anthropic (Claude Opus `High~XHigh`) 검증
> • Google 구현 → OpenAI 또는 Anthropic (`High~XHigh`) 검증
> **적용 pstack 스킬**: `/interrogate`, `/no-comments`, `/benchmark-checklist`(성능 변경 시), `verify-*`

---

## 프롬프트 본문

```text
[Goal]
Task {{TASK_ID}}의 구현 결과({{TARGET_BRANCH_OR_WORKTREE}})를 **교차 모델 적대적 검증(`/interrogate`)**하여, 실행·계약으로 증명된 결함이 없는지 판정하라.

[Verifier Strict Rules]
1. **읽기·실행 검증 전용**: 대상 코드를 직접 수정하거나 임의로 커밋/병합하지 마라 (임시 재현 테스트 실행 후 작업 트리는 깨끗하게 원복하라).
2. **증거 없는 지적 금지 (`/interrogate` + `prove-it-works`)**:
   - "문제가 될 수 있다", "가독성이 아쉽다", "이렇게 짜면 더 예쁠 것 같다" 같은 추측·취향 지적은 BLOCKER/MAJOR에 넣지 마라.
   - 오직 **직접 실행한 테스트/명령의 실패 출력** 또는 **`docs/PRD.md` / `docs/ARCH.md` / `docs/HARNESS.md`의 명시적 위반 라인**으로 증명된 결함만 `Proven Findings`에 올려라.
3. **체크리스트**:
   - [ ] `git diff {{BASE_BRANCH}}...HEAD` 전체 검토 — 허용 소유권(`{{ALLOWED_PATHS}}`) 외 파일 무단 수정 여부
   - [ ] `{{VERIFY_CMD}}` 직접 재실행 및 종료 코드 확인
   - [ ] `docs/PRD.md` 수락 기준(`{{TARGET_AC_IDS}}`) 및 `docs/ARCH.md` 인터페이스·에러·멱등성 계약 대조
   - [ ] 엣지케이스·동시성·보안(시크릿 노출, 입력 경계 검증 누락, 권한 우회) 공격 시도 및 재현 검증
   - [ ] 테스트가 구현 세부가 아니라 외부 관찰 동작을 검증하는지(`test-behavior-not-implementation`) 확인
   - [ ] 불필요한 주석(`/no-comments`)·과잉 추상화·데드 코드 점검 (치명적이지 않으면 Non-Blocking Notes에 기재)
   - [ ] 성능 수치가 주장된 경우 `/benchmark-checklist` 기준으로 측정 타당성 확인

[Required Output Schema — 반드시 이 형식을 정확히 따르라]
## VERIFICATION REPORT
- **Task ID**: {{TASK_ID}}
- **Target Branch / Worktree**: {{TARGET_BRANCH_OR_WORKTREE}}
- **Implementation Vendor -> Verifier Vendor**: {{IMPL_VENDOR}} -> {{VERIFIER_VENDOR}}
- **Verify Command**: `{{VERIFY_CMD}}` -> EXIT <코드>
- **VERDICT**: PASS | FAIL

### Proven Findings (실행·계약 근거가 증명된 결함만)
(없으면 "없음")
1. **[BLOCKER | MAJOR]** `<path>:<line>`
   - **증거(Repro)**: `<재현 명령 및 실제 에러/실패 출력 5줄 이내>`
   - **위반 기준**: `<docs/ARCH.md 섹션 또는 docs/PRD.md AC ID>`
   - **최소 수정 방향**: `<1~2줄>`

### Non-Blocking Notes (PASS를 막지 않는 참고 메모)
- (없으면 "없음")
```
