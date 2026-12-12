#!/usr/bin/env bash
# harness-flow 자체의 구조 검사. 인자가 있으면 작업 트리 대신 지정한 커밋을 읽는다.
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"

fail() {
  printf 'FAIL: %s\n' "$1" >&2
  exit 1
}

check_whitespace() {
  local base=$1 tip=$2
  if [[ -z "$base" ]]; then
    # 얕은 복제본에서도 부모의 유무를 커밋 객체에서 확인한다.
    base=$(git cat-file commit "$tip" | sed -n '2s/^parent //p')
  fi
  if [[ -z "$base" || "$base" =~ ^0+$ ]]; then
    base=$(git hash-object -t tree --stdin </dev/null)
  fi
  git cat-file -e "$base^{tree}" 2>/dev/null ||
    fail "비교 기준 커밋을 찾지 못했습니다. 이력을 가져온 뒤 다시 검사하세요: $base"
  git diff --check "$base" "$tip" --
}

tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
case $# in
  0)
    git diff --check
    git diff --cached --check
    if git rev-parse --verify -q HEAD >/dev/null; then
      check_whitespace "" HEAD
    fi
    git ls-files --cached --others --exclude-standard -z -- '*.md' > "$tmp/files"
    ;;
  2)
    tip=$(git rev-parse --verify "$2^{commit}")
    check_whitespace "$1" "$tip"
    mkdir "$tmp/tree"
    git archive --format=tar "$tip" | tar -xf - -C "$tmp/tree"
    cd "$tmp/tree"
    find . -type f -name '*.md' -print0 > "$tmp/files"
    ;;
  *) fail '사용법: bash scripts/check-harness.sh [기준 커밋 대상 커밋]' ;;
esac

for file in AGENTS.md CLAUDE.md README.md docs/development.md docs/architecture.md \
            docs/adoption.md harness/work.md harness/handoff.md evals/scenarios.md; do
  [[ -s "$file" ]] || fail "필수 문서가 없거나 비었습니다: $file"
done
grep -Fqx '@AGENTS.md' CLAUDE.md || fail 'CLAUDE.md의 @AGENTS.md 연결을 확인하세요.'

for name in review-changes setup-harness; do
  source_dir=.agents/skills/$name
  skill=$source_dir/SKILL.md
  shared=.claude/skills/$name
  [[ -s "$skill" ]] || fail "스킬이 없습니다: $skill"
  # 공용 스킬은 한 줄짜리 name과 description을 사용한다.
  awk -v name="$name" '
    NR == 1 { if ($0 != "---") exit 1; next }
    !closed && $0 == "---" { closed = 1; next }
    !closed && $0 == "name: " name { named = 1 }
    !closed && /^description: +[^[:space:]]/ { described = 1 }
    closed && /[^[:space:]]/ { body = 1 }
    END { if (!(named && described && body)) exit 1 }
  ' "$skill" || fail "스킬 이름·설명·본문을 확인하세요: $skill"

  if [[ -L "$shared" ]]; then
    [[ "$shared" -ef "$source_dir" ]] || fail "공용 스킬 연결이 잘못됐습니다: $shared"
  elif [[ -d "$shared" ]]; then
    diff -qr "$source_dir" "$shared" || fail "스킬 복사본을 동기화하세요: $shared"
  else
    fail "Claude 스킬 폴더를 찾을 수 없습니다. 링크 또는 복사본을 확인하세요: $shared"
  fi
done

for hook in .githooks/pre-commit .githooks/commit-msg .githooks/pre-push; do
  [[ -x "$hook" ]] || fail "훅 실행 권한이 없습니다: $hook"
  bash -n "$hook"
done
bash -n scripts/check-harness.sh
bash -n tests/check-harness.sh

# 인라인 상대 링크의 파일만 확인한다. 외부 URL과 섹션 이름은 제외한다.
while IFS= read -r -d '' file; do
  [[ -f "$file" ]] || continue
  while IFS= read -r target; do
    case "$target" in
      http://*|https://*|mailto:*|'#'*) continue ;;
    esac
    target=${target%%#*}
    [[ -n "$target" ]] || continue
    [[ -e "$(dirname "$file")/$target" ]] || fail "$file → 없는 로컬 링크: $target"
  done < <(grep -oE '\]\([^)]*\)' "$file" | sed 's/^](//; s/)$//' || true)
done < "$tmp/files"
printf 'PASS: harness-flow 문서·스킬·훅·공백 검사\n'
