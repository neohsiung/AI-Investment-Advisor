#!/bin/bash
# 由 dev-standard v0.23.2 產生，請勿手改；要改請改 dev-standard 的 components/wt，再跑 sync.py update
# wt.sh — 一個任務一個 worktree（來由：hermes scripts/dev/wt.sh，DD-2026-1008-agent-workflow）
#
#   wt.sh new <branch> [base]    從 base（預設：origin/HEAD 指的分支；沒有 origin 時用本機 main 或 master）開 <WT_ROOT>/<branch>；已在連結 worktree 的任務分支上就沿用
#   wt.sh list
#   wt.sh rm <branch> [--force]  移除 worktree 與本地分支（未合進預設基底的要 --force）
#
# 為什麼：在主要 checkout 上切分支，會讓正在跑的東西（cron、dev server、另一個 session）踩到別的版本，
# 兩個 session 的改動也會混在同一棵樹（hermes 2026-10-08 實際發生）。
#
# 設定（環境變數，或 repo 的 .dev-standard/wt.env）：
#   DEV_WT_REPO   主要 checkout（預設：目前 repo 的主要 worktree）
#   DEV_WT_ROOT   worktree 放哪（預設：<repo 所在目錄>/<repo 名>-wt）
#   new 之後若 repo 有可執行的 .dev-standard/wt-post-new.sh，會以 <worktree 路徑> <主要 checkout> 呼叫它
#   （hermes 用它註冊產生檔的 merge driver）。
set -euo pipefail

top=$(git rev-parse --path-format=absolute --git-common-dir 2>/dev/null | sed 's#/\.git$##') || true
REPO="${DEV_WT_REPO:-$top}"
[ -n "$REPO" ] || { echo "❌ 不在 git repo 裡，也沒設 DEV_WT_REPO" >&2; exit 2; }
if [ -f "$REPO/.dev-standard/wt.env" ]; then
  # shellcheck disable=SC1091
  . "$REPO/.dev-standard/wt.env"
fi
WT_ROOT="${DEV_WT_ROOT:-$(dirname "$REPO")/$(basename "$REPO")-wt}"

# 預設基底：有 origin 就 fetch 後讀 origin/HEAD，讀不到再試 origin/main、origin/master；
# 沒有 origin 就用本機 main、master。都找不到就報錯，不猜。
has_origin() { git -C "$REPO" remote get-url origin >/dev/null 2>&1; }
default_base() {
  local ref
  if has_origin; then
    ref=$(git -C "$REPO" symbolic-ref -q --short refs/remotes/origin/HEAD 2>/dev/null || true)
    [ -n "$ref" ] && { echo "$ref"; return 0; }
    for ref in origin/main origin/master; do
      git -C "$REPO" rev-parse -q --verify "$ref^{commit}" >/dev/null && { echo "$ref"; return 0; }
    done
  else
    for ref in main master; do
      git -C "$REPO" rev-parse -q --verify "refs/heads/$ref" >/dev/null && { echo "$ref"; return 0; }
    done
  fi
  echo "❌ 找不到預設基底（origin/HEAD、origin/main、origin/master、本機 main／master 都沒有），請明確給 base" >&2
  return 1
}

cmd="${1:-}"; shift || true
case "$cmd" in
  new)
    branch="${1:?branch 名稱，例：feat/xxx}"; base="${2:-}"
    # 已經在連結 worktree 的任務分支上（例：app 替 session 開好的 worktree）：沿用，不開第二棵。
    # app 隔離的 session 只能在自己那棵跑 git，另開的會被擋（watchface#55）。真的要另開：DEV_WT_NEW_ANYWAY=1。
    here_gd=$(git rev-parse --absolute-git-dir 2>/dev/null || true)
    here_cd=$(git rev-parse --path-format=absolute --git-common-dir 2>/dev/null || true)
    here_br=$(git symbolic-ref --short -q HEAD 2>/dev/null || true)
    here_repo=$( [ -n "$here_cd" ] && cd -P "${here_cd%/.git}" 2>/dev/null && pwd || true)
    want_repo=$(cd -P "$REPO" 2>/dev/null && pwd || true)
    if [ -z "${DEV_WT_NEW_ANYWAY:-}" ] && [ -n "$here_gd" ] && [ -n "$here_cd" ] && [ "$here_gd" != "$here_cd" ] \
       && [ -n "$here_repo" ] && [ "$here_repo" = "$want_repo" ] \
       && [ -n "$here_br" ] && [ "$here_br" != main ] && [ "$here_br" != master ]; then
      here=$(git rev-parse --show-toplevel)
      echo "↪ 已在 worktree ${here}（分支 ${here_br}），直接在這裡做，不另開 ${branch}；之後的分支是 ${here_br}，不是 ${branch}"
      echo "   要另開第二棵：DEV_WT_NEW_ANYWAY=1 再跑一次"
      exit 0
    fi
    dir="$WT_ROOT/${branch//\//-}"
    if has_origin; then git -C "$REPO" fetch -q origin; fi
    [ -n "$base" ] || base=$(default_base)
    mkdir -p "$WT_ROOT"
    git -C "$REPO" worktree add -q -b "$branch" "$dir" "$base"
    hook="$REPO/.dev-standard/wt-post-new.sh"
    if [ -x "$hook" ]; then
      "$hook" "$dir" "$REPO" || echo "❌ wt-post-new.sh 失敗，照它的訊息手動補做" >&2
    fi
    echo "✅ ${dir}  （${branch} ← ${base}）"            # 大括號必要：全形字元緊接變數名，某些 locale 的 bash 會當成名稱的一部分
    echo "   在那裡開 session：cd ${dir} && claude"
    ;;
  list)
    git -C "$REPO" worktree list
    ;;
  rm)
    branch="${1:?branch 名稱}"; force="${2:-}"
    dir="$WT_ROOT/${branch//\//-}"
    if has_origin; then git -C "$REPO" fetch -q origin; fi
    if [ "$force" != "--force" ]; then
      base=$(default_base)
      if ! git -C "$REPO" merge-base --is-ancestor "$branch" "$base" 2>/dev/null; then
        echo "❌ $branch 還沒合進 ${base} —— 確定不要了加 --force" >&2; exit 1
      fi
    fi
    git -C "$REPO" worktree remove ${force:+--force} "$dir"
    git -C "$REPO" branch -D "$branch" >/dev/null && echo "✅ 已移除 $dir 與本地分支 $branch"
    ;;
  *) sed -n '2,15p' "$0"; exit 2 ;;
esac
