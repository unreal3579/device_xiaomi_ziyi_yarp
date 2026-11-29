#
# Copyright (C) 2023 The Android Open Source Project
# Copyright (C) 2023 SebaUbuntu's TWRP device tree generator
#
# SPDX-License-Identifier: Apache-2.0
#
LOCAL_PATH := device/xiaomi/ziyi
DEVICE_PATH := device/xiaomi/ziyi

# Configure Virtual A/B  [YARP-S1]
# inherit-product-if-exists: отсутствующий в A16-манифесте файл не роняет lunch.
# Выбор варианта должен совпадать с ROM: adb shell getprop | grep virtual_ab
#   ro.virtual_ab.compression.enabled=true  -> virtual_ab_ota/compression.mk
#   ... + ro.virtual_ab.compression.xor.enabled=true -> virtual_ab_ota/compression_with_xor.mk (так у piano)
#   иначе -> virtual_ab_ota/launch_with_vendor_ramdisk.mk
$(call inherit-product-if-exists, $(SRC_TARGET_DIR)/product/virtual_ab_ota.mk)
#$(call inherit-product-if-exists, $(SRC_TARGET_DIR)/product/virtual_ab_ota/compression_with_xor.mk)

$(call inherit-product, $(SRC_TARGET_DIR)/product/core_64_bit_only.mk)

# [YARP-S1] updatable_apex.mk убран: при TW_EXCLUDE_APEX он рекавери не нужен

# The app "/system/bin/bootctl" doesn't currently exist in custom recoveries, so running it currently does nothing. So we added this.
#RECOVERY_BINARY_SOURCE_FILES += $(TARGET_OUT_EXECUTABLES)/bootctl

# Configure emulated_storage.mk
$(call inherit-product, $(SRC_TARGET_DIR)/product/emulated_storage.mk)

# Ramdisk-only recovery: ядра для проверки VINTF-требований нет (как у piano)
PRODUCT_OTA_ENFORCE_VINTF_KERNEL_REQUIREMENTS := false

# OTA Assert
TARGET_OTA_ASSERT_DEVICE := ziyi, ziyigl

#PRODUCT_PACKAGES += \
#    android.hardware.boot@1.2-impl-qti.recovery \

# Crypto  [YARP-S1] отключено до Stage 2: эти пакеты тянут старую TWRP-цепочку
# (qseecomd из /system/bin, keymaster 4.x, prepdecrypt.sh)
#PRODUCT_PACKAGES += \
#    qcom_decrypt \
#    qcom_decrypt_fbe

# FastbootD support
PRODUCT_PACKAGES += \
    android.hardware.fastboot@1.1-impl-mock \
    fastbootd

# Update engine
PRODUCT_PACKAGES += \
    update_engine \
    update_engine_sideload \
    update_verifier

PRODUCT_PACKAGES_DEBUG += \
    update_engine_client

PRODUCT_PACKAGES += \
    otapreopt_script \
    checkpoint_gc

# API
PRODUCT_SHIPPING_API_LEVEL  := 31
# [YARP-S1] VNDK в A16 устарел: если сборка ругнётся на эту строку — удалить
PRODUCT_TARGET_VNDK_VERSION := 31

# Boot control
PRODUCT_PACKAGES += \
    android.hardware.boot@1.2-impl-qti \
    android.hardware.boot@1.2-impl-qti.recovery \
    android.hardware.boot@1.2-service \
    bootctrl.xiaomi_sm8450 \
    bootctrl.xiaomi_sm8450.recovery

PRODUCT_PACKAGES_DEBUG += \
    bootctl

# Dynamic partitions
PRODUCT_USE_DYNAMIC_PARTITIONS := true
PRODUCT_BUILD_SUPER_PARTITION  := false

# Virtual A/B
AB_OTA_UPDATER := true
AB_OTA_PARTITIONS += \
    boot \
    dtbo \
    odm \
    product \
    recovery \
    system \
    system_ext \
    vbmeta \
    vbmeta_system \
    vendor \
    vendor_boot \
    vendor_dlkm

AB_OTA_POSTINSTALL_CONFIG += \
    RUN_POSTINSTALL_system=true \
    POSTINSTALL_PATH_system=system/bin/otapreopt_script \
    FILESYSTEM_TYPE_system=erofs \
    POSTINSTALL_OPTIONAL_system=true

AB_OTA_POSTINSTALL_CONFIG += \
    RUN_POSTINSTALL_vendor=true \
    POSTINSTALL_PATH_vendor=bin/checkpoint_gc \
    FILESYSTEM_TYPE_vendor=erofs \
    POSTINSTALL_OPTIONAL_vendor=true

# Soong namespaces
# [YARP-S1] namespace vendor/qcom/.../display убран: в минимальном манифесте его нет
PRODUCT_SOONG_NAMESPACES += \
	$(DEVICE_PATH)

# TWRP - Specifics
TW_THEME                := portrait_hdpi
TW_DEFAULT_LANGUAGE     := ru
TW_USE_TOOLBOX          := true
TW_INCLUDE_NTFS_3G      := true
#TW_INCLUDE_FUSE_EXFAT   := true
#TW_INCLUDE_FUSE_NTFS    := true
TW_INCLUDE_REPACKTOOLS  := true
TW_INCLUDE_RESETPROP    := true
TW_INCLUDE_LIBRESETPROP := true
TW_MAX_BRIGHTNESS       := 2047
TW_EXTRA_LANGUAGES      := true
TW_DEFAULT_BRIGHTNESS   := 204
TW_EXCLUDE_APEX         := true
TW_EXCLUDE_TWRPAPP      := true
TW_INCLUDE_FASTBOOTD    := true
TWRP_INCLUDE_LOGCAT     := true
TW_INCLUDE_PYTHON       := true

# TWRP notch offsets
TW_Y_OFFSET := 99
TW_H_OFFSET := -99

# Set panel refresh rate to 120 Hertz for smoother experience
# Possible supported frequencies: 30, 60, 90, 120
TW_FRAMERATE := 120

# Blacklist Goodix fingerprint. There's no reason to include this input in recovery
TW_INPUT_BLACKLIST := "uinput-goodix"

TW_CUSTOM_CPU_TEMP_PATH := "/sys/devices/virtual/thermal/thermal_zone50/temp"
TW_BRIGHTNESS_PATH      := "/sys/class/backlight/panel0-backlight/brightness"
TW_LOAD_VENDOR_MODULES  += synaptics_tcm_core_module.ko

TW_EXCLUDE_DEFAULT_USB_INIT            := true
TW_USE_SERIALNO_PROPERTY_FOR_DEVICE_ID := true

# [YARP-S1] haptics отключён: сервис vibratorfeature в Stage 1 не запускается
#TW_SUPPORT_INPUT_AIDL_HAPTICS          := true
#TW_SUPPORT_INPUT_AIDL_HAPTICS_FQNAME   := "IVibrator/vibratorfeature"
#TW_SUPPORT_INPUT_AIDL_HAPTICS_FIX_OFF  := true

# TWRP - Crypto
# [YARP-S1] крипто-флаги отключены до Stage 2
#TW_INCLUDE_CRYPTO               := true
#TW_INCLUDE_CRYPTO_FBE           := true
#TW_INCLUDE_FBE_METADATA_DECRYPT := true
#TW_FORCE_KEYMASTER_VER          := true
#BOARD_USES_QCOM_FBE_DECRYPTION  := true
PLATFORM_VERSION                := 99.87.36
PLATFORM_VERSION_LAST_STABLE    := $(PLATFORM_VERSION)
PLATFORM_SECURITY_PATCH         := 2099-12-31
VENDOR_SECURITY_PATCH           := $(PLATFORM_SECURITY_PATCH)
BOOT_SECURITY_PATCH             := $(PLATFORM_SECURITY_PATCH)

#TWRP Configuration
TW_NO_FLASH_CURRENT_TWRP    := true
RECOVERY_SDCARD_ON_DATA     := true
TW_NO_EXFAT_FUSE            := false
TW_HAS_EDL_MODE             := true
TW_BACKUP_EXCLUSIONS        := /data/fonts
TW_NO_SCREEN_BLANK          := true

# A/B related packages
#ENABLE_AB := true
#ENABLE_VIRTUAL_AB := true

# otacert  [YARP-S1] папка security/ с releasekey должна лежать в дереве, иначе сборка упадёт
PRODUCT_EXTRA_RECOVERY_KEYS += \
    $(DEVICE_PATH)/security/releasekey

BUILD_BROKEN_MISSING_REQUIRED_MODULES := true
