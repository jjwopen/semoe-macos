#!/bin/bash
# 개발용 설치: 빌드 → ~/Library/Input Methods에 복사 → 입력 소스 등록·활성화.
#   --system  /Library/Input Methods에 설치 (관리자 암호 필요, 보안 입력 중에도 쓸 수 있다)
#             이미 이렇게 설치했으면 없어도 같은 곳에 설치한다.
# 처음 설치 후 입력 소스가 목록에 안 보이면 로그아웃했다가 다시 로그인한다.
set -euo pipefail
cd "$(dirname "$0")/.."

BUNDLE_ID=io.github.jjwopen.inputmethod.Semoe
MODE_ID=$BUNDLE_ID.Chord
USER_DEST="$HOME/Library/Input Methods/SemoeIME.app"
SYSTEM_DEST="/Library/Input Methods/SemoeIME.app"

system=false
case "${1:-}" in
    --system) system=true ;;
    "") ;;
    *) echo "알 수 없는 옵션: $1" >&2; exit 2 ;;
esac
[[ "$EUID" -ne 0 ]] || { echo "sudo 없이 실행하세요." >&2; exit 1; }
# 전역 설치본이 있으면 같은 곳에 설치한다 (두 벌이 되지 않게).
[[ ! -d "$SYSTEM_DEST" ]] || system=true
if $system; then DEST="$SYSTEM_DEST"; else DEST="$USER_DEST"; fi
as_owner() { if $system; then sudo "$@"; else "$@"; fi; }

[[ "${SKIP_BUILD:-}" == 1 ]] || scripts/build-macos.sh

if $system; then sudo -v; fi
pkill -x SemoeIME 2>/dev/null || true
as_owner mkdir -p "$(dirname "$DEST")"
as_owner rm -rf "$DEST"
as_owner cp -R build/SemoeIME.app "$DEST"
if $system; then
    sudo chown -R root:wheel "$DEST"
    rm -rf "$USER_DEST"
fi

swift scripts/tis.swift register "$DEST"
# 모드가 있는 입력기는 상위 소스(번들 ID)와 모드를 모두 켜야 선택할 수 있다.
{ swift scripts/tis.swift enable "$BUNDLE_ID" && swift scripts/tis.swift enable "$MODE_ID"; } || echo "활성화 실패: 시스템 설정 → 키보드 → 입력 소스에서 '세모이'를 직접 추가하세요."
swift scripts/tis.swift status

# pkill 후에는 시스템이 입력기를 바로 다시 띄우지 않아, 이미 열린 문서에서는 영문이 그대로 들어간다.
open "$DEST"
[[ -f "$HOME/.semoe-dev/signing.keychain-db" ]] || \
    echo "참고: ad-hoc 서명은 빌드마다 서명이 바뀌어 '입력 모니터링' 권한이 풀린다. scripts/setup-dev-signing.sh를 한 번 실행하면 유지된다."
