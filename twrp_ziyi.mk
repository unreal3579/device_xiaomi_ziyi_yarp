# YARP / TWRP-Test twrp-16.0 : Xiaomi 13 Lite (ziyi), SM7450
$(call inherit-product, $(SRC_TARGET_DIR)/product/base.mk)
$(call inherit-product, vendor/twrp/config/common.mk)
$(call inherit-product, device/xiaomi/ziyi/device.mk)

PRODUCT_DEVICE       := ziyi
PRODUCT_NAME         := twrp_ziyi
PRODUCT_BRAND        := Xiaomi
PRODUCT_MODEL        := Xiaomi 13 Lite
PRODUCT_MANUFACTURER := Xiaomi
