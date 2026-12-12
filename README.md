# harness-flow

harness-flow는 Codex와 Claude Code로 개발할 때 여러 프로젝트에서 재사용할 수 있는 기본 하네스 템플릿이다.

작업 범위를 정하고, 필요한 문서를 찾고, 검증 결과를 남기는 방법을 공유한다. 실행 명령과 완료 기준은 각 프로젝트의 빌드 설정과 테스트에 맞춘다.

- 새 프로젝트나 기존 저장소에 도입하려면 [다른 프로젝트에 적용하기](#다른-프로젝트에-적용하기)부터 읽는다.
- 이 템플릿 자체를 수정하려면 [이 저장소에서 작업하기](#이-저장소에서-작업하기)를 따른다.

## 다른 프로젝트에 적용하기

먼저 대상 프로젝트의 지침, 개발 문서, 빌드 설정, 테스트와 CI를 확인한다. 같은 역할을 하는 문서가 있으면 그 위치에 필요한 부분만 병합한다.

| 구분 | 적용 방법 |
| --- | --- |
| 공통 원칙 | [AGENTS.md](AGENTS.md)의 작업 범위, 검증 결과 보고, 인계 원칙을 가져온다. |
| 프로젝트별로 작성 | 목적과 제약, 실행·검증 명령, 실제 문서 경로를 적는다. 명령을 찾지 못했다면 확인한 설정과 남은 질문을 기록한다. |
| 필요할 때 선택 | Claude Code 연결, 리뷰 스킬, 작업·인계 기록, Git 훅과 CI는 기존 환경에 맞춰 선택한다. |
| 이 저장소에만 유지 | 초기 구축 이력과 PR 번호, 하네스 자체의 검사 명령과 워크플로는 대상 프로젝트에 복사하지 않는다. |

[도입 안내](docs/adoption.md)에서 프로젝트용 `AGENTS.md` 예시와 스킬 배치 방법을 확인할 수 있다. [setup-harness](.agents/skills/setup-harness/SKILL.md)를 대상 프로젝트에서 사용할 수 있으면 아래와 같이 요청한다.

> 이 프로젝트에 기본 하네스를 적용해 줘. 기존 지침과 검사 경로를 유지하고 실제로 확인한 빌드·테스트 명령만 기록해 줘.

## 구성

| 위치 | 역할 |
| --- | --- |
| [AGENTS.md](AGENTS.md) · [CLAUDE.md](CLAUDE.md) | 공통 지침과 Claude Code 연결 |
| [개발 안내](docs/development.md) · [아키텍처](docs/architecture.md) | 검사 범위, 파일별 책임과 설계 근거 |
| [작업 기록](harness/work.md) · [세션 인계](harness/handoff.md) | 작업 목표, 검증 근거와 재개에 필요한 정보 |
| [setup-harness](.agents/skills/setup-harness/SKILL.md) · [review-changes](.agents/skills/review-changes/SKILL.md) | 하네스 도입과 읽기 전용 변경 리뷰 |
| [Git 훅](.githooks/) · [공통 검사](scripts/check-harness.sh) · [CI](.github/workflows/check.yml) | 커밋·푸시 및 CI에서 검사할 내용 |
| [회귀 검사](tests/check-harness.sh) · [동작 평가](evals/scenarios.md) | Git 검사 재현과 에이전트 행동 평가 |

## 이 저장소에서 작업하기

Git, Bash와 일반 셸 도구를 사용한다. 애플리케이션 서버나 DB는 필요 없다.

```bash
git clone https://github.com/jinyoung02/harness-flow.git
cd harness-flow
bash .githooks/pre-push
bash tests/check-harness.sh
```

로컬 훅은 선택 사항이다. 활성화하기 전에 [기존 훅과 설정 확인](docs/development.md#git-훅) 절차를 따른다. 설정값이 비어 있어도 기본 경로에 실행 중인 훅이 있을 수 있다.

첫 번째 검사는 작업 폴더를 확인한다. Git에서 푸시할 때는 대상 커밋별로 검사한다. 두 번째 명령은 임시 저장소에서 검사기의 정상·실패 사례를 재현한다. 자세한 [검사 범위](docs/development.md#검증)를 참고한다.

## 무엇이 자동으로 읽히는가

- Codex의 프로젝트 진입점은 `AGENTS.md`다. `harness/`와 `docs/`는 특별한 자동 실행 디렉터리가 아니며 진입점에 적힌 조건에 따라 읽는다.
- 스킬은 사용 조건을 담은 메타데이터로 선택하고 본문과 참고자료는 필요할 때 읽는다.
- 이 저장소의 `CLAUDE.md`는 `@AGENTS.md`로 공통 지침을 불러온다. `.claude/skills/`의 링크는 `.agents/skills/`의 원본을 가리킨다. 링크 대신 폴더를 복사하면 검사가 원본과 전체 내용을 비교한다.
- 문서는 모델에 전달되는 지침이다. 명령 실행과 차단은 실제 도구·Git 훅·CI 설정이 담당한다. CI를 병합 필수 조건으로 삼는 저장소 보호 규칙은 별도 설정이다.

## 유지 기준

반복되는 실수나 수동 절차가 관찰되면 가장 가까운 문서·스킬·검사를 보완한다. 자동 검사로 충분히 보호되는 규칙은 긴 지침으로 중복하지 않는다. 사용하지 않는 요소는 축소하거나 제거한다. 구조 점수나 문서 개수를 실제 작업의 정확성으로 해석하지 않는다.

## 참고

- [Codex의 AGENTS.md](https://learn.chatgpt.com/docs/agent-configuration/agents-md)
- [Codex 스킬 작성과 탐색 경로](https://learn.chatgpt.com/docs/build-skills)
- [Agent Skills 형식 명세](https://agentskills.io/specification)
- [Codex 커스터마이징](https://learn.chatgpt.com/docs/customization/overview)
- [OpenAI 하네스 엔지니어링 사례](https://openai.com/index/harness-engineering/)
- [Anthropic 장기 작업 하네스 사례](https://www.anthropic.com/research/effective-harnesses-for-long-running-agents)
- [Claude의 공용 지침 로딩](https://code.claude.com/docs/en/memory#agentsmd)
- [Claude 스킬과 연결 경로](https://code.claude.com/docs/en/skills#choose-where-skills-load)

이 저장소의 `docs/`, `harness/` 이름과 MD 상태 형식은 운영상 선택이다. 공식 제품이 특정 이름으로 인식하는 지침·스킬 파일과 구분한다.
