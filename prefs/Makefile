TARGET := iphone:clang:latest:15.0
ARCHS := arm64 arm64e

include $(THEOS)/makefiles/common.mk

BUNDLE_NAME := HideInstantsPrefs
HideInstantsPrefs_FILES := HIRootListController.m ../HIShared.m
HideInstantsPrefs_FRAMEWORKS := UIKit
HideInstantsPrefs_INSTALL_PATH := /Library/PreferenceBundles
HideInstantsPrefs_CFLAGS := -fobjc-arc -I..
HideInstantsPrefs_LDFLAGS := -undefined dynamic_lookup

include $(THEOS_MAKE_PATH)/bundle.mk

# Lop dong goi thu hai cho entry PreferenceLoader (bai hoc CallForward
# 1.0.0->1.0.1): ngoai file layout/ o goc du an, prefs tu copy entry.plist
# vao dung thu muc PreferenceLoader luc dong goi, log ro thanh cong/that bai
# ma khong lam chet build.
after-stage::
	@mkdir -p "$(THEOS_STAGING_DIR)/Library/PreferenceLoader/Preferences"
	@cp entry.plist "$(THEOS_STAGING_DIR)/Library/PreferenceLoader/Preferences/HideInstants.plist" && echo "HideInstantsPrefs: da copy entry vao PreferenceLoader" || echo "HideInstantsPrefs: CANH BAO - copy entry that bai"
