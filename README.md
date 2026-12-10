# harness-flow

AI 개발 지침, 스킬, 작업 흐름과 검증 기준을 관리하는 공통 구성.

짧은 지침으로 작업을 시작하고, 필요한 문서만 읽고, 기존 개발 도구로 검증한 결과를 다음 작업에 남긴다. 별도의 Python 실행기나 하네스용 JSON 설정 없이 MD 문서와 기존 Git·CI를 연결한다.

## 구조

```text
AGENTS.md                         핵심 규칙·검증 명령·조건별 문서 안내
CLAUDE.md                         @AGENTS.md로 공통 지침 가져오기
docs/
  development.md                  실행 환경·검증·프로젝트 적용 방법
  architecture.md                 책임 경계·중요한 결정·계약
  decisions/0001-md-first.md       MD 중심 구성을 선택한 이유
  plans/initial-setup.md           초기 구성의 범위와 완료 기준
harness/
  work.md                         현재 작업·완료 기준·상태·검증 결과
  handoff.md                      다음 세션에 필요한 결정·제한·다음 행동
.agents/skills/review-changes/
  SKILL.md                        요청받은 변경 리뷰 절차
  references/review-policy.md      결함을 선별하는 기준
.claude/skills/review-changes      공용 스킬 원본을 가리키는 심볼릭 링크
.githooks/
  pre-commit                      변경된 텍스트의 공백 오류 검사
  commit-msg                      커밋 메시지 형식 검사
  pre-push                        이 저장소의 문서·스킬·훅 구조 검사
.github/
  pull_request_template.md         변경 목적·실제 검증·남은 제한
  workflows/check.yml             로컬과 같은 하네스 검사 실행
```

## 이 저장소에서 작업하기

필요한 도구는 Git과 Bash다. 애플리케이션 실행 환경이나 DB는 없다.

```bash
git clone https://github.com/jinyoung02/harness-flow.git
cd harness-flow
bash .githooks/pre-push
```

로컬 훅은 선택 사항이다. `git config --get core.hooksPath`로 기존 설정을 확인하고 다른 훅과 충돌하지 않을 때 활성화한다.

```bash
git config core.hooksPath .githooks
```

이 저장소의 검사는 문서 링크, 공용 스킬 연결, 메타데이터와 훅 문법 등을 확인한다. 대상 애플리케이션의 기능이 동작함을 검증하는 테스트는 아니다. 검사 범위와 실패 확인 방법은 [개발 안내](docs/development.md#검증)에 있다.

## 다른 프로젝트에 적용하기

1. 기존 지침·개발 문서·빌드·테스트·CI부터 확인한다.
2. `AGENTS.md`에는 대상 프로젝트의 목적, 중요한 제약, 실제 검증 명령과 문서 경로를 넣는다. 이 레포의 자체 검사 명령을 애플리케이션 완료 명령으로 그대로 사용하지 않는다.
3. [개발 안내](docs/development.md)와 [아키텍처](docs/architecture.md)의 역할을 기존 문서와 병합한다. 같은 사실을 두 문서에 복사하지 않는다.
4. [작업 기록](harness/work.md)은 실제 대상 작업으로 초기화한다. 이 레포의 초기 구성 완료 기록을 복사해 대상 프로젝트의 완료 증거로 쓰지 않는다.
5. 여러 세션에 걸치는 작업에서 [인계 문서](harness/handoff.md)를 사용한다. 복잡한 변경에만 계획을 만들고 오래 유지할 결정만 기록한다.
6. 스킬·Git 훅·CI는 필요한 부분을 선택해 기존 구성과 병합한다. 이 레포의 `pre-push`와 CI는 하네스 자체 검사이므로, 대상 프로젝트에서는 기존 빌드·테스트 명령으로 교체하거나 연결한다.

새 저장소에 공통 구성을 복사해 시작하거나, 기존 저장소의 필요한 파일만 병합할 수 있다. 자동 설치·자동 동기화·자동 커밋 기능은 없다. 빈 폴더를 채우기 위한 문서와 스킬은 추가하지 않는다.

## 무엇이 자동으로 읽히는가

- Codex의 프로젝트 진입점은 `AGENTS.md`다. `harness/`와 `docs/`는 특별한 자동 실행 디렉터리가 아니며 진입점에 적힌 조건에 따라 읽는다.
- 스킬은 사용 조건을 담은 메타데이터로 선택하고 본문과 참고자료는 필요할 때 읽는다.
- Claude용 `CLAUDE.md`는 공통 지침을 import한다. 스킬 원본은 `.agents/skills/` 한 곳에서 관리한다. Windows 등에서 심볼릭 링크를 사용할 수 없다면 같은 스킬을 Claude의 공식 경로로 별도 배치하고 원본과 동기화한다.
- 문서는 모델에 전달되는 지침이다. 명령 실행과 차단은 실제 도구·Git 훅·CI 설정이 담당한다. CI를 병합 필수 조건으로 삼는 저장소 보호 규칙은 별도 설정이다.

## 유지 기준

반복되는 실수나 수동 절차가 관찰되면 가장 가까운 문서·스킬·검사를 보완한다. 자동 검사로 충분히 보호되는 규칙은 긴 지침으로 중복하지 않는다. 사용하지 않는 요소는 축소하거나 제거한다. 구조 점수나 문서 개수를 실제 작업의 정확성으로 해석하지 않는다.

## 참고

- [Codex의 AGENTS.md](https://learn.chatgpt.com/docs/agent-configuration/agents-md)
- [Codex 커스터마이징](https://learn.chatgpt.com/docs/customization/overview)
- [OpenAI 하네스 엔지니어링 사례](https://openai.com/index/harness-engineering/)
- [Anthropic 장기 작업 하네스 사례](https://www.anthropic.com/research/effective-harnesses-for-long-running-agents)
- [Claude의 공용 지침 로딩](https://code.claude.com/docs/en/memory#agentsmd)
- [Claude 스킬과 연결 경로](https://code.claude.com/docs/en/skills#choose-where-skills-load)

이 저장소의 `docs/`, `harness/` 이름과 MD 상태 형식은 운영상 선택이다. 공식 제품이 특정 이름으로 인식하는 지침·스킬 파일과 구분한다.
