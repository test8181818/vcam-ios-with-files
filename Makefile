ARCHS = arm64 arm64e
TARGET := iphone:clang:16.5:14.0

INSTALL_TARGET_PROCESSES = mediaserverd cameracaptured

# Select with: make package PROFILE=rootful|rootless|roothide
PROFILE ?= rootless
ifeq ($(PROFILE),rootful)
  THEOS_PACKAGE_SCHEME =
  TARGET = iphone:clang:16.5:14.0
else ifeq ($(PROFILE),roothide)
  THEOS_PACKAGE_SCHEME = roothide
  TARGET = iphone:clang:16.5:15.0
else
  THEOS_PACKAGE_SCHEME = rootless
  TARGET = iphone:clang:16.5:15.0
endif

include $(THEOS)/makefiles/common.mk

TWEAK_NAME = vcam vcamui

vcam_FILES = Tweak.x image_utils.m Shared/VCamConfig.m
vcamui_FILES = SpringBoardHook.xm Shared/VCamConfig.m
vcam_CFLAGS = -fobjc-arc -Wno-deprecated-declarations -DVCAM_PROFILE=\"$(PROFILE)\"
vcamui_CFLAGS = -fobjc-arc -Wno-deprecated-declarations -DVCAM_PROFILE=\"$(PROFILE)\"
vcam_FRAMEWORKS = AVFoundation CoreMedia CoreVideo CoreImage Foundation UIKit
vcamui_FRAMEWORKS = Foundation UIKit UniformTypeIdentifiers

include $(THEOS_MAKE_PATH)/tweak.mk
