#!/usr/bin/env bash
#
# urecho corne 로컬 빌드 (Docker, CI 와 동일 toolchain).
#
# 사전조건: Docker Desktop 실행 중. (west/Zephyr SDK 는 컨테이너 안에 있으므로
#           로컬에 python/cmake/zephyr-sdk 설치 불필요 — python 3.14 호환성 문제도 회피.)
#
# 사용법:
#   ./build.sh           # corne_left + corne_right 둘 다 빌드
#   ./build.sh left      # 한쪽만
#   ./build.sh --pristine ...  # west update 다시 + 클린 빌드
#
# 산출물: 저장소 루트에 corne_left.uf2 / corne_right.uf2 (nice_nano 더블탭 마운트에 복사).

set -euo pipefail

IMAGE="zmkfirmware/zmk-build-arm:stable"
ROOT="$(cd "$(dirname "$0")" && pwd)"

# 빌드할 쪽 결정
HALVES=(left right)
if [[ "${1:-}" == "left" || "${1:-}" == "right" ]]; then
    HALVES=("$1")
fi

echo ">> Docker 이미지 확인 ($IMAGE)"
docker image inspect "$IMAGE" >/dev/null 2>&1 || docker pull "$IMAGE"

docker run --rm \
    -v "$ROOT:/workspaces/zmk-config" \
    -w /workspaces/zmk-config \
    "$IMAGE" bash -lc '
        set -e
        if [ ! -d .west ]; then
            echo ">> west workspace 초기화 (config/west.yml)"
            west init -l config
        fi
        echo ">> west update (zmk + zephyr + modules 가져오기, pin 된 버전)"
        west update
        west zephyr-export

        for half in '"${HALVES[*]}"'; do
            echo ">> 빌드: corne_$half (boardsource_blok/rp2040/zmk)"
            west build -p -s zmk/app -d "build/$half" -b boardsource_blok/rp2040/zmk -- \
                -DSHIELD="corne_$half" \
                -DZMK_CONFIG=/workspaces/zmk-config/config
            cp "build/$half/zephyr/zmk.uf2" "corne_$half.uf2"
            echo ">> 산출: corne_$half.uf2"
        done
    '

echo ">> 빌드 완료:"
for half in "${HALVES[@]}"; do
    ls -lh "$ROOT/corne_$half.uf2" 2>/dev/null || echo "  (corne_$half.uf2 없음 — 빌드 실패?)"
done
