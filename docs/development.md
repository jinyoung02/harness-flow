# 개발 안내

이 문서는 harness-flow 자체의 실행과 검증을 설명한다. 다른 프로젝트에 적용할 때는 기존 개발 문서를 재사용하고 실제 런타임·의존성·명령에 맞게 조정한다.

## 실행 환경

- Git 저장소와 Bash가 필요하다. `awk`, `grep`, `sed`, `find`, `diff`, `tar`, `mktemp` 등 일반적인 셸 도구를 사용한다.
- 애플리케이션 서버, DB, 패키지 설치 과정은 없다.
- Python·Node 실행기와 별도 JSON 설정을 추가하지 않는다. Git 훅은 필요한 기존 도구를 호출하는 작은 셸 파일로 유지한다.
- macOS와 Linux의 Bash에서 검사한다. Windows에서는 Git Bash 또는 WSL 등 실제 훅이 실행되는 환경을 확인한다.

## 검증

저장소 루트에서 작업 중인 파일을 확인한 뒤, 검사 코드나 CI를 변경했다면 회귀 검사까지 실행한다.

```bash
bash .githooks/pre-push
bash tests/check-harness.sh
```

[검사 코드](../scripts/check-harness.sh)는 필수 문서, Markdown의 인라인 상대 링크, Claude 지침 연결, 두 스킬의 이름·한 줄 설명·본문 유무, 공용 링크 또는 복사본 일치 여부, 훅의 문법·실행 권한을 확인한다. 외부 URL, 링크의 섹션 이름, 전체 Markdown·YAML 문법, 애플리케이션 기능은 검사하지 않는다.

| 실행 경로 | 구조 검사 대상 | 공백 검사 범위 |
| --- | --- | --- |
| 인자 없이 직접 실행 | 작업 폴더의 추적 파일과 무시되지 않은 새 Markdown | 작업 트리, 스테이징, HEAD가 있으면 첫 부모부터 HEAD까지 |
| Git pre-push | Git이 전달한 각 푸시 대상 커밋 | 원격의 기존 커밋부터 새 커밋까지 |
| CI push | 이벤트의 새 커밋 | 직전 원격 커밋부터 새 커밋까지 |
| CI pull_request | GitHub가 만든 병합 결과 | 대상 브랜치의 기준 커밋부터 병합 결과까지 |
| CI 수동 실행 | 선택한 커밋 | 첫 부모부터 선택한 커밋까지 |

[Git의 푸시 대상 정보](https://git-scm.com/docs/githooks#_pre_push)와 [GitHub Actions의 이벤트별 커밋](https://docs.github.com/en/actions/reference/workflows-and-actions/events-that-trigger-workflows)에 맞춰 비교 범위를 정한다. 푸시와 CI에서는 `git archive`로 임시 폴더에 대상 파일을 풀어 검사한다. 작업 폴더나 인덱스를 전환하지 않는다. 삭제되는 참조는 건너뛴다. 새 원격 참조와 부모 없는 첫 커밋의 공백은 빈 트리와 비교한다. 첫 커밋 전에는 직접 실행 시 커밋 비교만 생략한다.

이력이 얕거나 강제 푸시 등으로 기준 커밋이 로컬에 없으면 비교를 중단한다. 기준 이력을 확보한 뒤 `bash scripts/check-harness.sh 기준SHA 대상SHA`로 같은 범위를 재현할 수 있다. CI는 비교 이력을 확보하도록 `fetch-depth: 0`을 사용한다.

[회귀 검사](../tests/check-harness.sh)는 임시 Git 저장소에서 잘못된 링크, 여러 푸시 대상, 스킬 누락·불일치, 공백과 줄바꿈 등을 재현한다. 지침과 스킬의 판단 품질은 [동작 평가](../evals/scenarios.md)로 따로 확인한다.

### 변경 중 공백과 훅 문법만 확인하기

```bash
git diff --check &&
  git diff --cached --check &&
  bash -n .githooks/pre-commit &&
  bash -n .githooks/commit-msg &&
  bash -n .githooks/pre-push &&
  bash -n scripts/check-harness.sh &&
  bash -n tests/check-harness.sh
```

부분 검사를 실행했다면 어떤 검사를 마쳤는지 구분해 보고한다. 이 저장소에는 실행할 애플리케이션 테스트가 없으며, 이를 애플리케이션 테스트 통과로 기록하지 않는다.

### 실패 확인

검사는 실패한 파일이나 연결 경로를 터미널에 출력하고 0이 아닌 종료 코드로 끝난다. CI에서는 [Harness checks](../.github/workflows/check.yml) 로그를 확인한다. 원인과 가장 가까운 지침·링크·검사부터 수정하고 같은 명령으로 재검증한다.

작업 기록이 필요한 변경은 [현재 작업](../harness/work.md)에 명령·결과·검증 범위를 남긴다. 설명이나 리뷰만 요청받았다면 답변에 보고한다. 코드 버전이 확정된 뒤에는 커밋이나 CI 실행 링크를 연결할 수 있다. 변경 후에는 오래된 성공 기록이 현재 버전에도 유효한지 판단한다.

## Git 훅

저장소 루트에서 설정의 출처와 실제 훅 경로를 확인한다.

```bash
git config --show-origin --get core.hooksPath
git rev-parse --git-path hooks
```

첫 명령에 출력이 없어도 두 번째 명령이 가리키는 디렉터리에 실행 가능한 훅이 있는지 확인한다. 경로를 바꾸면 기존 디렉터리의 훅은 자동으로 함께 실행되지 않는다. 기존 훅이 있으면 그 실행 경로를 유지하고 필요한 검사만 연결한다.

기존 훅과 충돌하지 않고 로컬 훅을 사용하기로 한 경우에만 이 저장소에서 활성화한다.

```bash
git config --local core.hooksPath .githooks
```

- `pre-commit`: 스테이징된 공백 오류를 검사한다. 자동 포맷·자동 스테이징을 수행하지 않는다.
- `commit-msg`: `type(scope): 설명` 또는 `type: 설명` 형식이다. scope는 선택이다. 허용 type은 `feat`, `fix`, `docs`, `style`, `refactor`, `test`, `chore`, `perf`, `ci`, `build`, `revert`다. Git의 표준 병합·되돌리기 메시지와 임시 fixup·squash 메시지는 허용한다.
- `pre-push`: 이 저장소의 하네스 구조와 공백을 검사한다. 네트워크나 프로젝트 상태를 변경하지 않는다.

로컬 훅은 우회될 수 있다. [CI](../.github/workflows/check.yml)는 공통 검사와 회귀 검사를 실행한다. 병합 차단이 필요하면 저장소 관리자가 해당 상태 검사를 보호 규칙에 연결해야 한다.

## 프로젝트에 적용할 때

[도입 안내](adoption.md)를 참고해 대상 프로젝트의 개발 문서에 실행 환경, 설치·시작 명령, 테스트 데이터 관리, 외부 API 대체 방법과 보고서 위치를 필요한 만큼 정리한다. 테스트가 운영 데이터·실제 메일·과금 API를 사용하는지 확인하고 경계를 설명한다.

검증 명령의 원본은 기존 빌드 설정에 둔다. 예를 들어 Gradle의 `check`가 실제로 어떤 테스트·정적 검사를 포함하는지 확인한 뒤 AGENTS.md·훅·CI가 그 명령을 사용하도록 연결한다. 명령 이름만 보고 검사 범위를 추정하지 않는다. 본 저장소의 문서 검사를 그대로 복사해 애플리케이션 완료 조건으로 삼지 않는다.
