LOCAL_PATH := $(call my-dir)

ifeq ($(TARGET_DEVICE),ziyi)
include $(call all-subdir-makefiles,$(LOCAL_PATH))
endif
