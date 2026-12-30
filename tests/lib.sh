# shellcheck shell=bash
# 테스트 공용 도구. 임시 HOME 을 만들어 실제 홈을 건드리지 않게 한다.
set -uo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SANDBOX="$(mktemp -d)"
trap 'rm -rf "$SANDBOX"' EXIT
FAILED=0

check() {
    local name="$1"
    shift
    if "$@"; then
        echo "ok   - $name"
    else
        echo "FAIL - $name"
        FAILED=1
    fi
}

new_home() { mktemp -d "$SANDBOX/home.XXXXXX"; }
is_empty() { [ -z "$1" ]; }
same_text() { [ "$1" = "$2" ]; }
