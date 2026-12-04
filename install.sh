#!/bin/bash
# TokenPeek · macOS one-line installer
#
#   curl -fsSL https://0xtack.github.io/TokenPeek/install.sh | sh
#   curl -fsSL https://0xtack.github.io/TokenPeek/install.sh | sh -s -- --version 1.13
#   curl -fsSL https://0xtack.github.io/TokenPeek/install.sh | sh -s -- --uninstall
#
# 不做任何联网之外的事：下载官方 Release、校验 SHA-256、装进 /Applications、打开。

set -euo pipefail

REPO="0xTack/TokenPeek"
SITE="https://0xtack.github.io/TokenPeek"
APP_BUNDLE="TokenPeek.app"
BUNDLE_ID="local.deepseekcost"
DATA_DIR="$HOME/Library/Application Support/DeepSeekCost"

VERSION=""
DEST=""
UNINSTALL=0
PURGE=0
OPEN_APP=1

info() { printf '\033[1;36m▸\033[0m %s\n' "$*"; }
ok()   { printf '\033[1;32m✓\033[0m %s\n' "$*"; }
warn() { printf '\033[1;33m!\033[0m %s\n' "$*" >&2; }
die()  { printf '\033[1;31m✗\033[0m %s\n' "$*" >&2; exit 1; }

usage() {
  cat <<'EOF'
TokenPeek installer

  --version <x.y>   安装指定版本（默认最新）
  --dir <path>      安装到指定目录（默认 /Applications）
  --uninstall       卸载 App（保留用量数据）
  --purge           卸载并删除本机数据
  --no-open         安装后不自动打开（用于脚本/CI）
  -h, --help        显示帮助
EOF
}

while [ $# -gt 0 ]; do
  case "$1" in
    --version|-v) VERSION="${2:-}"; shift 2 ;;
    --dir)        DEST="${2:-}"; shift 2 ;;
    --uninstall)  UNINSTALL=1; shift ;;
    --purge)      UNINSTALL=1; PURGE=1; shift ;;
    --no-open)    OPEN_APP=0; shift ;;
    -h|--help)    usage; exit 0 ;;
    *)            die "未知参数：$1（--help 查看用法）" ;;
  esac
done

[ "$(uname -s)" = "Darwin" ] || die "这个脚本只支持 macOS；Windows 请下载 Release 里的 zip。"

quit_running() {
  pgrep -f "$APP_BUNDLE/Contents/MacOS/" >/dev/null 2>&1 || return 0
  info "退出正在运行的 TokenPeek…"
  osascript -e 'tell application "TokenPeek" to quit' >/dev/null 2>&1 || true
  pkill -f "$APP_BUNDLE/Contents/MacOS/" 2>/dev/null || true
  for _ in 1 2 3 4 5; do
    pgrep -f "$APP_BUNDLE/Contents/MacOS/" >/dev/null 2>&1 || return 0
    sleep 0.4
  done
  pkill -9 -f "$APP_BUNDLE/Contents/MacOS/" 2>/dev/null || true
}

if [ "$UNINSTALL" -eq 1 ]; then
  info "卸载 TokenPeek…"
  quit_running
  removed=0
  for d in "/Applications/$APP_BUNDLE" "$HOME/Applications/$APP_BUNDLE"; do
    [ -d "$d" ] && { rm -rf "$d"; ok "已删除 $d"; removed=1; }
  done
  rm -f "$HOME/Library/LaunchAgents/$BUNDLE_ID.plist"
  [ "$removed" -eq 1 ] || warn "没有找到已安装的 TokenPeek"
  if [ "$PURGE" -eq 1 ]; then
    rm -rf "$DATA_DIR"
    ok "已删除本机数据 $DATA_DIR"
  else
    info "用量数据保留在：${DATA_DIR}（加 --purge 可一并删除）"
  fi
  exit 0
fi

# ---- 环境检查 ----
os_major=$(sw_vers -productVersion | cut -d. -f1)
[ "$os_major" -ge 14 ] 2>/dev/null || die "需要 macOS 14 Sonoma 或更高版本，当前是 $(sw_vers -productVersion)。"

case "$(uname -m)" in
  arm64)  SUFFIX="AppleSilicon"; ARCH_LABEL="Apple Silicon" ;;
  x86_64) SUFFIX="Intel";        ARCH_LABEL="Intel" ;;
  *)      die "不认识的架构：$(uname -m)" ;;
esac

info "TokenPeek 安装器 · $(sw_vers -productName) $(sw_vers -productVersion) · $ARCH_LABEL"

# ---- 解析版本号 ----
api_json=$(curl -fsSL --connect-timeout 10 --max-time 20 \
  -H "Accept: application/vnd.github+json" \
  "https://api.github.com/repos/$REPO/releases/latest" 2>/dev/null || true)

if [ -z "$VERSION" ]; then
  VERSION=$(printf '%s' "$api_json" \
    | sed -n 's/.*"tag_name"[[:space:]]*:[[:space:]]*"v\{0,1\}\([0-9][0-9.]*\)".*/\1/p' \
    | head -1)
fi
if [ -z "$VERSION" ]; then
  VERSION=$(curl -fsSL --connect-timeout 10 --max-time 15 "$SITE/assets/releases.js" 2>/dev/null \
    | sed -n 's/.*"version"[[:space:]]*:[[:space:]]*"\([0-9][0-9.]*\)".*/\1/p' \
    | head -1)
fi
[ -n "$VERSION" ] || die "取不到最新版本号，请检查网络，或到 https://github.com/$REPO/releases 手动下载。"

ASSET="TokenPeek-${VERSION}-${SUFFIX}.zip"
URL="https://github.com/$REPO/releases/download/v${VERSION}/${ASSET}"

# Release 列表里存在就精确取，否则按规则拼出来
from_api=$(printf '%s' "$api_json" \
  | grep -o '"browser_download_url"[[:space:]]*:[[:space:]]*"[^"]*'"$ASSET"'"' \
  | sed 's/.*"\(https[^"]*\)"/\1/' | head -1 || true)
[ -n "$from_api" ] && URL="$from_api"

if ! curl -fsIL --connect-timeout 10 --max-time 20 -o /dev/null "$URL" 2>/dev/null; then
  if [ "$SUFFIX" = "Intel" ]; then
    die "v$VERSION 没有 Intel 版本。可看 https://github.com/$REPO/releases 选带 Intel 的旧版本，或用源码自行编译。"
  fi
  die "下载地址不可用（v${VERSION} / $SUFFIX），请到 https://github.com/$REPO/releases 检查。"
fi

# ---- 下载 + 校验 ----
tmp=$(mktemp -d "${TMPDIR:-/tmp}/tokenpeek.XXXXXX")
had_old=0
dest=""
backup="$tmp/previous.app"

restore_and_clean() {
  rc=$?
  if [ "$rc" -ne 0 ] && [ "$had_old" -eq 1 ] && [ -n "$dest" ] && [ ! -d "$dest/$APP_BUNDLE" ]; then
    warn "安装中断，正在恢复上一版本…"
    ditto "$backup" "$dest/$APP_BUNDLE" 2>/dev/null && ok "已恢复上一版本" || warn "恢复失败，请手动重新下载。"
  fi
  rm -rf "$tmp"
  exit "$rc"
}
trap restore_and_clean EXIT

info "下载 TokenPeek ${VERSION}（${ARCH_LABEL}）…"
curl -fL --retry 3 --retry-delay 1 --connect-timeout 15 --progress-bar \
  -o "$tmp/$ASSET" "$URL"

expected=$(curl -fsSL --connect-timeout 10 --max-time 15 "$SITE/assets/releases.js" 2>/dev/null \
  | awk -v f="\"$ASSET\"" '
      index($0, "\"file\"") && index($0, f) { hit = 1 }
      hit && /"sha256"/ {
        line = $0
        sub(/.*"sha256"[[:space:]]*:[[:space:]]*"/, "", line)
        sub(/".*/, "", line)
        print line
        exit
      }
    ' || true)

if [ -n "$expected" ]; then
  actual=$(shasum -a 256 "$tmp/$ASSET" | awk '{print $1}')
  [ "$actual" = "$expected" ] || die "SHA-256 校验失败，文件可能损坏，请重试。"
  ok "SHA-256 校验通过"
else
  warn "没有找到官方校验值，跳过校验"
fi

ditto -x -k "$tmp/$ASSET" "$tmp/extract" || die "解压失败，安装包可能损坏。"
src=$(find "$tmp/extract" -maxdepth 2 -name "$APP_BUNDLE" -print -quit)
[ -n "$src" ] || die "安装包里没有找到 。"

# ---- 安装 ----
if [ -n "$DEST" ]; then
  dest="${DEST%/}"
  mkdir -p "$dest" 2>/dev/null || die "无法创建目录：$dest"
elif [ -w /Applications ]; then
  dest="/Applications"
else
  dest="$HOME/Applications"
  mkdir -p "$dest"
  warn "/Applications 不可写，改装到 $dest"
fi

if [ -d "$dest/$APP_BUNDLE" ]; then
  had_old=1
  ditto "$dest/$APP_BUNDLE" "$backup"
fi

quit_running
rm -rf "$dest/$APP_BUNDLE"
ditto "$src" "$dest/$APP_BUNDLE"
xattr -dr com.apple.quarantine "$dest/$APP_BUNDLE" 2>/dev/null || true

ok "已安装：$dest/$APP_BUNDLE"

if [ "$OPEN_APP" -eq 1 ]; then
  open "$dest/$APP_BUNDLE" 2>/dev/null || warn "已安装，但自动打开失败，请手动打开。"
fi

cat <<EOF

TokenPeek ${VERSION} 已就绪（${ARCH_LABEL}）
  · 图标在菜单栏右侧，找不到就看 README 的「菜单栏里找不到图标」
  · 更新：重新运行这条命令
  · 卸载：curl -fsSL $SITE/install.sh | sh -s -- --uninstall
EOF
