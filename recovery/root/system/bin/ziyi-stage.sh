#!/system/bin/sh
#
# Даёт сервисам безопасного стека (qseecomd, keymint, gatekeeper) вид на /vendor
# (и /odm, если есть) из рамдиска, поверх которого рекавери не может ничего смонтировать.
#
# Подход взят из дерева piano (piano-stage.sh): рекавери монтирует установленные vendor/odm
# поверх /vendor и /odm (чтобы прочитать свойства и загрузить модули) и убивает их
# пользователей перед размонтированием; сервисы, запущенные оттуда, перезапускались init'ом
# уже из установленных разделов. Поэтому сервисы запускаются из /twrplib — приватного tmpfs,
# чьи bind-монтирования всегда указывают на рамдиск.

LIB=/twrplib

mkdir -p "${LIB}"
mount -t tmpfs -o mode=0755 tmpfs "${LIB}" || exit 1
# init монтирует / как shared; монтирование поверх /vendor не должно попадать в эти bind'ы.
mount -o rprivate none "${LIB}" || exit 1

# Симлинки /odm/bin и /odm/etc, если есть, ведут в несуществующий /vendor/odm.
for d in bin etc; do
    [ -L "/odm/${d}" ] && rm "/odm/${d}" && mkdir "/odm/${d}"
done

for p in vendor odm; do
    [ -d "/${p}" ] || continue
    mkdir -p "${LIB}/${p}"
    mount -o bind "/${p}" "${LIB}/${p}" || exit 1
    mount -o private none "${LIB}/${p}"
done

# Prebuilt-файлы в рамдиске могут терять бит исполнения.
chmod 0755 "${LIB}"/vendor/bin/* "${LIB}"/vendor/bin/hw/* 2>/dev/null
exit 0
