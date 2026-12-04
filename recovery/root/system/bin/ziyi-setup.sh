#!/system/bin/sh
#
# Подготовка безопасного стека для ROM, установленной в активном слоте (по образцу piano-setup.sh).
# ОДИН набор блобов (под текущую прошивку); выбор вариантов по прошивке — будущая «универсализация».
#
# KeyMint привязывает ключи к версии ОС и патч-уровням, с которыми запущен, и отказывается
# от blob'ов или обновляет их при несовпадении с установленной ROM. Поэтому до старта KeyMint
# читаем настоящие значения из установленных system и vendor. Если прочитать не удалось,
# остаются значения времени сборки: они намеренно старые, и при несовпадении расшифровка
# не пройдёт, а не обновит ключи ROM.

LOG_TAG=ziyi-setup
SLOT=$(getprop ro.boot.slot_suffix)
MNT=/tmp/ziyi

log_msg() {
    echo "I:${LOG_TAG}: $1" >> /tmp/recovery.log
    echo "${LOG_TAG}: $1" > /dev/kmsg
}

# Первое совпадение: build.prop может повторять ключ, init берёт первое.
read_prop() {
    grep -m1 "^$2=" "$1" 2>/dev/null | cut -d= -f2-
}

# read_prop_any <ключ> <файл1> <файл2> ... — первое найденное значение.
read_prop_any() {
    key=$1; shift
    for f in "$@"; do
        v=$(read_prop "$f" "$key")
        [ -n "$v" ] && { echo "$v"; return; }
    done
}

mount_ro() {
    dev=/dev/block/mapper/$1${SLOT}
    mkdir -p "${MNT}/$1"
    i=0
    while [ ! -e "${dev}" ] && [ "${i}" -lt 10 ]; do
        sleep 1
        i=$((i + 1))
    done
    # Сток поставляется с erofs; некоторые кастомы используют ext4.
    mount -t erofs -o ro "${dev}" "${MNT}/$1" 2>/dev/null ||
        mount -t ext4 -o ro "${dev}" "${MNT}/$1" 2>/dev/null ||
        log_msg "cannot mount ${dev}"
}

set_prop() {
    if [ -z "$2" ]; then
        log_msg "$1 not found in the installed ROM, keeping $(getprop "$1")"
        return
    fi
    resetprop "$1" "$2"
    log_msg "$1=$2"
}

# Запустить сервис и дождаться running. Старт может быть отклонён, пока TWRP
# кратко монтирует что-то поверх /vendor, поэтому повторяем.
start_service() {
    i=0
    while [ "${i}" -lt 5 ]; do
        [ "$(getprop "init.svc.$1")" = running ] && return 0
        setprop ctl.start "$1"
        sleep 1
        i=$((i + 1))
    done
    log_msg "$1 did not start"
    return 1
}

mount_ro vendor
mount_ro system

# persist нужен qseecomd (его listeners читают persist); перемонтируем, если рекавери его отпустил.
mkdir -p /mnt/vendor/persist
grep -q " /mnt/vendor/persist " /proc/mounts ||
    mount -t ext4 -o noatime,nosuid,nodev /dev/block/bootdevice/by-name/persist /mnt/vendor/persist ||
    log_msg "cannot mount persist"

# qseecomd грузит trusted-приложения из /vendor/firmware_mnt (образ modem). Рекавери размонтирует
# его вместе с /vendor, когда отпускает установленный vendor, поэтому при необходимости возвращаем.
mkdir -p /vendor/firmware_mnt
if [ ! -d /vendor/firmware_mnt/image ]; then
    if [ -d /firmware/image ]; then
        mount -o bind /firmware /vendor/firmware_mnt ||
            log_msg "cannot bind /firmware to /vendor/firmware_mnt"
    else
        mount -t vfat -o ro,shortname=lower,uid=1000,gid=1000,dmask=227,fmask=337 \
            /dev/block/bootdevice/by-name/modem${SLOT} /vendor/firmware_mnt ||
            log_msg "cannot mount the modem image"
    fi
fi

# Свойства из установленной ROM (до старта KeyMint).
S1=${MNT}/system/system/build.prop
S2=${MNT}/system/build.prop
V1=${MNT}/vendor/build.prop
V2=${MNT}/vendor/etc/build.prop
set_prop ro.build.version.release "$(read_prop_any ro.build.version.release "$S1" "$S2")"
set_prop ro.build.version.security_patch "$(read_prop_any ro.build.version.security_patch "$S1" "$S2")"
set_prop ro.vendor.build.security_patch "$(read_prop_any ro.vendor.build.security_patch "$V1" "$V2")"

umount "${MNT}/system" 2>/dev/null
umount "${MNT}/vendor" 2>/dev/null

chmod 0660 /dev/qseecom /dev/dma_heap/qcom,qseecom /dev/dma_heap/qcom,qseecom-ta 2>/dev/null
chown system:drmrpc /dev/qseecom /dev/dma_heap/qcom,qseecom /dev/dma_heap/qcom,qseecom-ta 2>/dev/null 
# Безопасный стек. Узел /dev/qseecom может появиться только после загрузки модулей.
#i=0
#while [ ! -e /dev/qseecom ] && [ "${i}" -lt 15 ]; do
#    sleep 1
#    i=$((i + 1))
#done
#[ -e /dev/qseecom ] || log_msg "/dev/qseecom не появился: проверьте загрузку модулей (TW_LOAD_VENDOR_MODULES)"
#chmod 0660 /dev/qseecom 2>/dev/null
#chown system:drmrpc /dev/qseecom 2>/dev/null

start_service vendor.qseecomd
# qseecomd выставляет это свойство, когда listeners зарегистрированы.
i=0
while [ "$(getprop vendor.sys.listeners.registered)" != true ] && [ "${i}" -lt 15 ]; do
    sleep 1
    i=$((i + 1))
done
[ "$(getprop vendor.sys.listeners.registered)" = true ] ||
    log_msg "vendor.sys.listeners.registered не выставлено (qseecomd не зарегистрировал listeners)"

# ssgtzd (необязательно): в стоке стартует вместе с qseecomd. Не фатально, если его нет или он упал.
if [ -x /twrplib/vendor/bin/ssgtzd ]; then
    start_service vendor.ssgtzd || log_msg "ssgtzd не стартовал (для KeyMint/gatekeeper он, вероятно, не обязателен)"
else
    log_msg "ssgtzd отсутствует в рамдиске — пропускаю"
fi

# HIDL keymaster 4.1: ROM стартует его вместе с KeyMint. Нужен ли он на самом деле — выяснит лог.
# Требует hwservicemanager; если его нет, сервис не зарегистрируется (не фатально).
log_msg "hwservicemanager: svc=$(getprop init.svc.hwservicemanager) ready=$(getprop hwservicemanager.ready) disabled=$(getprop hwservicemanager.disabled)"
if [ -x /twrplib/vendor/bin/hw/android.hardware.keymaster@4.1-service-qti ]; then
    start_service vendor.keymaster-4-1 || log_msg "keymaster-4-1 не стартовал"
else
    log_msg "keymaster@4.1 отсутствует в рамдиске — пропускаю"
fi

# KeyMint: для расшифровки метаданных нужен он, и TWRP ждёт его ограниченное время.
start_service vendor.keymint-qti
# Gatekeeper нужен только для PIN/графического ключа. Он HIDL (1.0), требует hwservicemanager.
start_service gatekeeper-1-0

setprop ziyi.setup.done 1
log_msg "done"
