#!/usr/bin/env bash
# Проверки дерева до/после сборки.
# Usage: device/xiaomi/ziyi/tools/check_tree.sh [out/target/product/ziyi]
DEV="$(cd "$(dirname "$0")/.." && pwd)"
OUT="${1:-}"
RT="$DEV/recovery/root"

echo "== 1. Prebuilt-либы с тем же именем, что и собираемые рекавери =="
if [ -n "$OUT" ] && [ -d "$OUT/symbols/system/lib64" ]; then
  find "$RT" -name '*.so' | while read -r f; do
    b=$(basename "$f")
    [ -e "$OUT/symbols/system/lib64/$b" ] && echo "DUP: ${f#$DEV/}  (собирается рекавери)"
  done
else
  echo "(пропущено: передайте out/target/product/ziyi после первой сборки)"
fi

echo; echo "== 2. Бинарники без бита исполнения в исходниках =="
find "$RT" -type f \( -path '*/bin/*' \) ! -perm -u+x | sed "s#$DEV/##"

echo; echo "== 3. Глобальные export LD_LIBRARY_PATH =="
grep -rnE "^\s*export LD_LIBRARY_PATH" "$RT" --include="*.rc" | sed "s#$DEV/##"

echo; echo "== 4. Сервисы, стартующие на 'on init' =="
grep -rn -A6 "^on init" "$RT" --include='*.rc' | grep -E "^\S+-[0-9]+-\s+start " | sed "s#$DEV/##"

echo; echo "== 5. Провайдеры ключей в рамдиске (должен остаться один набор) =="
find "$RT" -type f \( -name '*keymaster*' -o -name '*keymint*' -o -name '*gatekeeper*' -o -name 'qseecomd' \) | sed "s#$DEV/##"
