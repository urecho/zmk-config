#!/usr/bin/env bash
#
# nice_nano UF2 flash 헬퍼 (macOS).
#
# 사용법:
#   ./flash.sh left      # 왼쪽 half flash
#   ./flash.sh right     # 오른쪽 half flash
#
# 동작:
#   1) 해당 half 의 리셋 버튼을 빠르게 "더블탭" -> NICENANO 볼륨이 마운트됨
#   2) 이 스크립트가 마운트를 감지해 corne_<side>.uf2 를 복사 -> 보드 자동 재부팅
#
# 무선 corne 는 양쪽을 따로 flash 해야 함 (left, right 각각 실행).
# .uf2 는 먼저 ./build.sh 로 생성해 둘 것.

set -euo pipefail

SIDE="${1:-}"
[[ "$SIDE" == "left" || "$SIDE" == "right" ]] || { echo "사용법: $0 left|right"; exit 1; }

ROOT="$(cd "$(dirname "$0")" && pwd)"
UF2="$ROOT/corne_$SIDE.uf2"
[[ -f "$UF2" ]] || { echo "오류: $UF2 없음. 먼저 ./build.sh 실행."; exit 1; }

echo ">> corne_$SIDE 의 리셋 버튼을 빠르게 더블탭하세요. NICENANO 마운트 대기중 (최대 60s)..."
VOL=""
for _ in $(seq 1 60); do
    VOL=$(ls -d /Volumes/NICENANO* 2>/dev/null | head -1 || true)
    [[ -n "$VOL" ]] && break
    sleep 1
done
[[ -n "$VOL" ]] || { echo "시간초과: NICENANO 미감지. 더블탭 타이밍 확인."; exit 1; }

echo ">> $VOL 감지. corne_$SIDE.uf2 복사 중..."
# UF2 부트로더는 쓰기 완료 직후 보드를 재부팅하며 볼륨을 unmount 하므로
# cp 가 I/O 에러로 끝날 수 있음 (정상). 그래서 실패를 무시한다.
cp "$UF2" "$VOL/" 2>/dev/null || true
sync
echo ">> corne_$SIDE flash 완료 (보드가 자동 재부팅됨)."
