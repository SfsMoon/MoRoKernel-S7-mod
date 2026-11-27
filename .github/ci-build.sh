#!/bin/bash
# Неинтерактивная сборка MoRoKernel, вариант "(1) S7 Edge - Samsung OREO" из build.sh.
# Берём функции из build.sh (до интерактивного меню), подставляем тулчейн и не удаляем Image/dtb.
set -eo pipefail
cd "$(dirname "$0")/.."
: "${CROSS_COMPILE:?CROSS_COMPILE not set}"

LIB=/tmp/moro-build-lib.sh
sed -n '1,/^# PROGRAM START/p' build.sh \
  | sed -e "s|^export BUILD_CROSS_COMPILE=.*|export BUILD_CROSS_COMPILE=${CROSS_COMPILE}|" \
        -e 's|^export BUILD_JOB_NUMBER=.*|export BUILD_JOB_NUMBER=$(nproc)|' \
        -e 's|mv \$RDIR/arch/\$ARCH/boot/Image |cp $RDIR/arch/$ARCH/boot/Image |' \
        -e 's|mv \$RDIR/arch/\$ARCH/boot/dtb.img |cp $RDIR/arch/$ARCH/boot/dtb.img |' \
  > "$LIB"
# shellcheck disable=SC1090
source "$LIB"

OS=twOreo
ANDROID=8
MTP=sam
GPU=r29
MODEL=G935
OS_DEFCONFIG=$DEFCONFIG_OREO
DEVICE_DEFCONFIG=$DEFCONFIG_S7EDGE
PERMISSIVE=yes
ZIP=yes
ZIP_NAME=$K_NAME-$OS-$MODEL-$K_BASE-$K_VERSION-ci${GITHUB_RUN_NUMBER:-0}.zip

# build.sh MoRo не рассчитан на set -e (rm *.dtb без файлов и т.п.) — гоним как есть,
# а результат проверяем явно ниже
set +e +o pipefail
MAIN
set -eo pipefail

for f in arch/arm64/boot/Image arch/arm64/boot/dtb.img "build/$ZIP_NAME"; do
  [ -s "$f" ] || { echo "ERROR: missing build output $f"; exit 1; }
done

mkdir -p out
cp arch/arm64/boot/Image arch/arm64/boot/dtb.img out/
cp .config out/kernel.config
cp "build/$ZIP_NAME" out/
cp ./*-build.log out/ 2>/dev/null || true
ls -la out/
