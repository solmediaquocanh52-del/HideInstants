TARGET := iphone:clang:latest:15.0
ARCHS := arm64 arm64e
INSTALL_TARGET_PROCESSES := Messenger

include $(THEOS)/makefiles/common.mk

TWEAK_NAME := HideInstants
HideInstants_FILES := Tweak.x HIShared.m
HideInstants_FRAMEWORKS := UIKit
HideInstants_CFLAGS := -fobjc-arc

SUBPROJECTS += prefs

include $(THEOS_MAKE_PATH)/tweak.mk
include $(THEOS_MAKE_PATH)/aggregate.mk
