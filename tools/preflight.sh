#!/usr/bin/env bash
# Проверка дерева ДО lunch: за один проход показывает то, что lunch выдаёт по одной ошибке.
# Из корня исходников:
#   bash device/xiaomi/ziyi/tools/preflight.sh --early   # после repo sync только build/make
#   bash device/xiaomi/ziyi/tools/preflight.sh           # после полного repo sync
# Код возврата 1, если найдена ошибка, которая точно уронит сборку.
D="${DEVICE_PATH:-device/xiaomi/ziyi}"
EARLY=0; [ "${1:-}" = "--early" ] && EARLY=1
fail=0
[ -d build/make ] || { echo "запускайте из корня исходников"; exit 2; }

echo "== inherit-product (без -if-exists) =="
while read -r p; do
  [ -z "$p" ] && continue
  f=${p//\$(SRC_TARGET_DIR)/build\/make\/target}
  f=${f//\$(LOCAL_PATH)/$D}; f=${f//\$(DEVICE_PATH)/$D}
  if [ $EARLY = 1 ] && [[ "$f" == vendor/* ]]; then echo "(пропуск: $f — ещё не синхронизирован)"; continue; fi
  if [ -e "$f" ]; then echo "ok      $f"; else echo "НЕТ     $f   <- lunch упадёт"; fail=1; fi
done < <(grep -hE 'inherit-product,' "$D"/*.mk | grep -vE '^[[:space:]]*#' | grep -v if-exists \
         | sed -E 's/.*inherit-product, *//; s/\)[[:space:]]*$//' | sort -u)
echo "(inherit-product-if-exists не проверяется: при отсутствии файла строку пропустят молча)"

if [ $EARLY = 0 ]; then
  echo; echo "== PRODUCT_SOONG_NAMESPACES =="
  while read -r n; do
    [ -z "$n" ] && continue
    if [ -d "$n" ]; then echo "ok      $n"; else echo "НЕТ     $n   <- Soong упадёт"; fail=1; fi
  done < <(grep -A4 'PRODUCT_SOONG_NAMESPACES' "$D/device.mk" | grep -vE '^[[:space:]]*#' \
           | grep -oE '(vendor|hardware|external|packages)/[A-Za-z0-9_./-]+' | sort -u)
  [ -e vendor/twrp/config/common.mk ] && echo "ok      vendor/twrp/config/common.mk" \
    || { echo "НЕТ     vendor/twrp/config/common.mk"; fail=1; }
fi

echo; echo "== Файлы дерева =="
for f in "$D/prebuilt/kernel" "$D/security/releasekey.x509.pem" \
         "$D/recovery/root/system/etc/recovery.fstab" "$D/recovery/root/init.recovery.usb.rc"; do
  if [ -e "$f" ]; then echo "ok      $f"; else echo "НЕТ     $f"; fail=1; fi
done

echo; echo "== Доступные lunch-релизы =="
ls build/release/release_configs 2>/dev/null | head -20
exit $fail
