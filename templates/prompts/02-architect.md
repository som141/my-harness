# Stage 2 킥오프 — 아키텍트 & 멀티모델 반론 (Architect + Red Team)

> **1차 설계 모델**: Claude Opus (`XHigh`)
> **반론/Arena 모델**: GPT/Codex 플래그십 (`XHigh`) + Gemini 플래그십 (`XHigh`)
> **적용 pstack 스킬**: `/architect`, `/arena`(Orca 멀티모델), `/blast-radius`, `/statechart`
> **핵심 원칙**: `foundational-thinking`, `model-the-domain`, `boundary-discipline`, `type-system-discipline`

---

## Step 2-A. 아키텍처 & 계약서 초안 작성 (Claude Opus `XHigh`)

```text
너는 {{PROJECT_NAME}}의 수석 아키텍트다. `docs/PRD.md`를 읽고 pstack의 `/architect` 방식으로 설계하라.
아직 기능 구현 코드는 작성하지 마라.

[필수 산출물]
1. `docs/ARCH.md` (templates/ARCH.md.tmpl 기반):
   - 핵심 데이터 구조와 타입(`foundational-thinking`, `type-system-discipline`)을 먼저 고정하라.
   - 여러 Orca 워커가 `--worktree new-child`에서 파일 충돌 없이 병렬 개발할 수 있도록 **파일 소유권 맵(File Ownership Map)**을 디렉토리/글롭 단위로 명확히 분할하라.
   - 공용 타입·스키마·계약 파일은 단독 선행 Wave(Wave 0)로 격리하라.
   - API/WebSocket/Queue/DB 계약과 에러·멱등성 규칙을 못 박아라.
   - 복잡한 상태 전이나 동시성 불변식이 있으면 `/statechart` 형식으로 시각화하라.
   - 기존 코드 수정이 포함되면 `/blast-radius` 방식으로 영향 범위를 코드 근거와 함께 실증하라.
2. `docs/HARNESS.md` (templates/HARNESS.md.tmpl 기반):
   - 완료 기준(DoD), 단일 검증 명령, 실패 루프 상수, 수정 금지 영역을 확정하라.
```

---

## Step 2-B. 멀티모델 레드팀 반론 & Arena (Orca 워커로 GPT/Codex `XHigh` · Gemini `XHigh` 투입)

```text
너는 {{PROJECT_NAME}}의 적대적 아키텍처 리뷰어다.
`docs/PRD.md`, `docs/ARCH.md`, `docs/HARNESS.md`를 읽고 아래 5가지 관점으로 설계를 깨뜨려라:

1. 병렬 개발 충돌: 같은 Wave의 워커들이 동시에 수정하게 될 숨은 공유 파일/상태가 있는가?
2. 동시성·정합성·보안 허점: 레이스 컨디션, 중복 실행(비멱등성), 인증/권한 누락 지점이 있는가?
3. 모호한 계약: 백엔드/프론트/워커 간 필드명·에러코드·상태값 해석이 갈릴 여지가 있는가?
4. 과잉 설계(`laziness-protocol`): 지금 마일스톤에 불필요한 추상화나 레이어가 들어가 있는가?
5. 테스트 불가능성: `PRD.md`의 AC 중 자동 검증이 불가능하게 설계된 부분이 있는가?

[출력 형식]
- 치명도 순(CRITICAL / MAJOR / MINOR)으로 정리하고, 각 항목에 구체적 대안을 제시하라.
- 설계 대안이 갈리는 핵심 지점은 트레이드오프 표(`/arena` 비교 형식)로 정리하라.
- 추측성 일반론은 금지한다. 반드시 문서의 특정 섹션/계약을 인용하라.
```
