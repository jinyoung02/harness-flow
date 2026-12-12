#!/usr/bin/env bash
# 실제 저장소와 네트워크를 변경하지 않고 Git 훅 입력과 검사 범위를 재현한다.
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
mkdir "$tmp/repo"
cp -R .agents .claude .githooks .github .gitattributes .gitignore *.md docs evals harness scripts tests "$tmp/repo"
# 호출 환경의 GIT_DIR, GIT_INDEX_FILE 등이 실제 저장소를 가리키지 않도록 격리한다.
unset $(git rev-parse --local-env-vars)
cd "$tmp/repo"
export GIT_CONFIG_NOSYSTEM=1 GIT_CONFIG_GLOBAL=/dev/null LC_ALL=C
git init -q
git config user.name 'Harness test'
git config user.email 'test@example.invalid'
git config core.hooksPath /dev/null

reject() {
  local reason=$1
  shift
  if "$@" > "$tmp/log" 2>&1 || ! grep -Fq "$reason" "$tmp/log"; then
    printf '예상한 오류가 없습니다: %s\n' "$reason" >&2
    cat "$tmp/log" >&2
    exit 1
  fi
}

check() { bash .githooks/pre-push; }
push_check() { bash .githooks/pre-push origin test; }
ref() { printf 'refs/heads/test %s refs/heads/test %s\n' "$1" "$2"; }

git add .
printf 'docs(harness): test\r\n' > "$tmp/message"
bash .githooks/commit-msg "$tmp/message"
printf 'invalid message\n' > "$tmp/message"
reject '커밋 제목' bash .githooks/commit-msg "$tmp/message"
check
git commit -qm 'initial snapshot'
base=$(git rev-parse HEAD)
zero=$(printf '%*s' "${#base}" '' | tr ' ' 0)
check
ref "$base" "$zero" | push_check
ref "$zero" "$base" | push_check

# 작업 트리에서만 보이는 문서가 푸시 대상의 잘못된 링크를 가리지 못해야 한다.
printf '\n[문서](missing.md)\n' >> README.md
reject 'missing.md' check
git add README.md
git commit -qm 'broken reference'
broken=$(git rev-parse HEAD)
printf 'local only\n' > missing.md
check
ref "$broken" "$base" | reject 'missing.md' push_check
git add missing.md
git commit -qm 'add missing file'
fixed=$(git rev-parse HEAD)
{ ref "$fixed" "$base"; ref "$broken" "$base"; } | reject 'missing.md' push_check

# 현재 작업 트리가 잘못돼도 유효한 커밋 자체는 통과한다.
skill=.agents/skills/setup-harness
mv "$skill/SKILL.md" "$tmp/original"
sed -n '1,4p' "$tmp/original" > "$skill/SKILL.md"
reject '본문' check
ref "$fixed" "$base" | push_check
cp "$tmp/original" "$skill/SKILL.md"
mv .claude/skills/setup-harness "$tmp/link"
if ln -s ../../.agents/skills/review-changes .claude/skills/setup-harness; then
  reject '연결이 잘못' check
  mv .claude/skills/setup-harness "$tmp/wrong-link"
fi
cp -R "$skill" .claude/skills/
check
printf 'stale\n' >> .claude/skills/setup-harness/SKILL.md
reject '동기화' check
mv .claude/skills/setup-harness "$tmp/copy"
mv "$tmp/link" .claude/skills/setup-harness

# 첫 번째 커밋의 공백 오류는 두 번째 커밋이 정상이더라도 전체 범위에서 검출한다.
printf 'bad  \n' > whitespace.txt
git add whitespace.txt
reject 'whitespace.txt' bash .githooks/pre-commit
git commit -qm 'whitespace'
previous=$(git rev-parse HEAD)
printf 'clean\n' >> missing.md
git add missing.md
git commit -qm 'unrelated'
tip=$(git rev-parse HEAD)
ref "$tip" "$fixed" | reject 'whitespace.txt' push_check
bash scripts/check-harness.sh "$previous" "$tip"
git clone -q --depth=1 "file://$PWD" "$tmp/shallow"
(cd "$tmp/shallow" && reject '비교 기준' check)
git clone -q -c core.autocrlf=true --no-local . "$tmp/crlf"
(cd "$tmp/crlf" && check)

# 복사본과 하위 참고 자료를 Git에서 다시 꺼낼 때도 원본과 줄바꿈이 같아야 한다.
for name in review-changes setup-harness; do
  mv ".claude/skills/$name" "$tmp/$name.saved"
  cp -R ".agents/skills/$name" .claude/skills/
done
git add -- .claude/skills
git commit -qm 'test: Claude 스킬을 폴더 복사본으로 구성' --allow-empty
git clone -q -c core.autocrlf=true --no-local . "$tmp/crlf-copies"
(cd "$tmp/crlf-copies" && check)
printf 'PASS: 하네스 회귀 검사\n'
