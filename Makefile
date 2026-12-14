APP_NAME := Burgherr
URL := https://burgherrgame.com/app/3d.html
BUILD_DIR := build
TEST_PROFILE := $(BUILD_DIR)/test-profile
WINDOW_STATE_PROFILE := $(BUILD_DIR)/window-state-profile
EXPECTED_GPU := AMD
EXPECTED_DISPLAY_GPU := Intel
GPU_DISK_CACHE_SIZE_KB := 262144
HIGH_QUALITY := burgfried.aufloesung=1 burgfried.qualitaet=hoch
MEDIUM_QUALITY := burgfried.aufloesung=0.85 burgfried.qualitaet=normal
LOW_QUALITY := burgfried.aufloesung=0.7 burgfried.qualitaet=niedrig
CEF_VERSION := 158.0.7+g8900448+chromium-158.0.8127.108
CEF_SHA1_macosarm64 := 065a3f6ef3b792f634a000043e66904435a40b9f
CEF_SHA1_macosx64 := 7bbdda4e68b311ad5b62aa163b64e3afbfd870c1
CEF_SHA1_windows64 := 2b5634cb982bdac9463a161e009240fcb2601726
CEF_DOWNLOADS := https://cef-builds.spotifycdn.com
CEF_DIR := $(BUILD_DIR)/cef/$(CEF_VERSION)

ifeq ($(OS),Windows_NT)

ROOT := $(shell cygpath -m '$(CURDIR)')
VERSION := $(shell awk -F '[<>]' 'found { print $$3; exit } /CFBundleShortVersionString/ { found = 1 }' Info.plist)
PLATFORM := windows64
APP := $(BUILD_DIR)/$(PLATFORM)/Release
APP_BINARY := $(APP)/$(APP_NAME).exe
PACKAGE := $(BUILD_DIR)/$(PLATFORM)/package/$(APP_NAME)
ZIP := $(BUILD_DIR)/$(APP_NAME)-$(VERSION)-windows-x64.zip
WINDOWS_ICON := $(BUILD_DIR)/$(PLATFORM)/$(APP_NAME).ico
RCEDIT_VERSION := 2.0.0
RCEDIT_SHA1 := d210d5297a17a15deec1c19359b6f9fe1861092e
RCEDIT := $(BUILD_DIR)/rcedit/$(RCEDIT_VERSION)/rcedit-x64.exe
SOURCES := CMakeLists.txt Info.plist $(wildcard src/*.h src/*.cc src/win/*)
SHA1_CHECK := sha1sum -c -

.PHONY: all zip test test-launch test-sandbox-read-access test-gpu-preference test-exe-resources test-webgl-gpu test-webgpu-gpu test-gpu-disk-cache-size test-cef-download test-reload-game test-fullscreen clean
.SECONDARY: $(CEF_DIR)/$(PLATFORM).tar.bz2 $(CEF_DIR)/$(PLATFORM)/cmake/FindCEF.cmake

all: $(APP_BINARY)

$(APP_BINARY): $(CEF_DIR)/$(PLATFORM)/cmake/FindCEF.cmake $(SOURCES) Makefile $(WINDOWS_ICON) $(RCEDIT)
	cmake -S . -B $(BUILD_DIR)/$(PLATFORM) -A x64 \
		-DPROJECT_ARCH=x86_64 \
		-DCEF_ROOT=$(ROOT)/$(CEF_DIR)/$(PLATFORM) \
		-DAPP_NAME=$(APP_NAME) \
		-DAPP_URL=$(URL) \
		-DAPP_VERSION=$(VERSION)
	cmake --build $(BUILD_DIR)/$(PLATFORM) --config Release --parallel $(NUMBER_OF_PROCESSORS)
	$(RCEDIT) $@ --set-icon $(WINDOWS_ICON) \
		--set-file-version $(VERSION) \
		--set-product-version $(VERSION) \
		--set-version-string ProductName $(APP_NAME) \
		--set-version-string FileDescription $(APP_NAME) \
		--set-version-string InternalName $(APP_NAME) \
		--set-version-string OriginalFilename $(APP_NAME).exe
	touch $@

$(WINDOWS_ICON): assets/icon.png ico.py
	mkdir -p $(@D)
	python3 -I ico.py $< $@

$(RCEDIT):
	mkdir -p $(@D)
	curl -fsSL -o $@.part https://github.com/electron/rcedit/releases/download/v$(RCEDIT_VERSION)/rcedit-x64.exe
	echo "$(RCEDIT_SHA1)  $@.part" | $(SHA1_CHECK)
	mv $@.part $@

zip: $(ZIP)

$(ZIP): $(APP_BINARY)
	rm -rf $(PACKAGE) $@
	mkdir -p $(@D) $(PACKAGE)
	cp -r $(APP)/. $(PACKAGE)
	rm -f $(PACKAGE)/*.exp $(PACKAGE)/*.lib $(PACKAGE)/*.pdb
	powershell.exe -NoProfile -Command "Compress-Archive -Path '$(PACKAGE)' -DestinationPath '$@'"

test: test-launch test-sandbox-read-access test-gpu-preference test-exe-resources test-webgl-gpu test-webgpu-gpu test-gpu-disk-cache-size test-cef-download test-reload-game test-fullscreen

test-launch: $(APP_BINARY)
	@rm -rf $(TEST_PROFILE)
	@test "$$(BURGHERR_PROFILE=$(ROOT)/$(TEST_PROFILE) test/page-title.sh $(APP_BINARY) 'data:text/html,<title>result:ok</title>')" = ok || { echo "expected the page to load"; exit 1; }
	@test -d $(TEST_PROFILE) || { echo "expected the profile in $(TEST_PROFILE)"; exit 1; }
	@echo "Launch: profile in $(TEST_PROFILE)"

test-sandbox-read-access: $(APP_BINARY)
	@BURGHERR_PROFILE=$(ROOT)/$(TEST_PROFILE) test/windows/sandbox-read-access.sh $(APP_BINARY)

test-gpu-preference: $(APP_BINARY)
	@BURGHERR_PROFILE=$(ROOT)/$(TEST_PROFILE) test/windows/gpu-preference.sh $(APP_BINARY)

test-exe-resources: $(APP_BINARY)
	@test/windows/exe-resources.sh $(APP_BINARY) $(APP_NAME) $(VERSION)

test-reload-game: $(APP_BINARY)
	@BURGHERR_PROFILE=$(ROOT)/$(TEST_PROFILE) test/windows/reload-game.sh $(APP_BINARY) '^r'
	@BURGHERR_PROFILE=$(ROOT)/$(TEST_PROFILE) test/windows/reload-game.sh $(APP_BINARY) '{F5}'

test-fullscreen: $(APP_BINARY)
	@BURGHERR_PROFILE=$(ROOT)/$(TEST_PROFILE) test/windows/fullscreen.sh $(APP_BINARY)

else

ROOT := $(CURDIR)
INSTALL_DIR := $(HOME)/Applications
VERSION := $(shell plutil -extract CFBundleShortVersionString raw Info.plist)
APP := $(BUILD_DIR)/$(APP_NAME).app
APP_BINARY := $(APP)/Contents/MacOS/$(APP_NAME)
ZIP := $(BUILD_DIR)/$(APP_NAME)-$(VERSION)-macos-universal.zip
ICON_MASTER := $(BUILD_DIR)/icon.png
ICONSET := $(BUILD_DIR)/AppIcon.iconset
ICNS := $(BUILD_DIR)/AppIcon.icns
ICON_SIZES := 16 32 128 256 512
ICON_BACKGROUND := assets/landscape.jpg
ICON_BACKGROUND_CROP := 818 108 918
ICON_BACKGROUND_BLUR := 6
ICON_BORDER_WIDTH := 32
ICON_ARTWORK := assets/castle.png
ICON_ARTWORK_SCALE := 0.62
ICON_ARTWORK_CENTER_Y := 0.40
INSTALLED_APP := $(INSTALL_DIR)/$(APP_NAME).app
SIGN_IDENTITY ?= -
PART ?= patch
ARCHS := arm64 x86_64
PLATFORMS := macosarm64 macosx64
ARCH_macosarm64 := arm64
ARCH_macosx64 := x86_64
SOURCES := CMakeLists.txt Info.plist helper-Info.plist $(wildcard src/*.h src/*.cc src/mac/*)
PLATFORM_APP_BINARIES := $(PLATFORMS:%=$(BUILD_DIR)/%/Release/$(APP_NAME).app/Contents/MacOS/$(APP_NAME))
SHA1_CHECK := shasum -a 1 -c -

.PHONY: all zip install uninstall bump test test-display-gpu test-high-performance-gpu-switch test-webgl-gpu test-webgpu-gpu test-gpu-disk-cache-size test-cef-download test-architectures test-signature test-bluetooth-usage-description test-reload-game test-fullscreen test-window-state test-bump clean
.SECONDARY: $(PLATFORMS:%=$(CEF_DIR)/%.tar.bz2) $(PLATFORMS:%=$(CEF_DIR)/%/cmake/FindCEF.cmake)

all: $(APP_BINARY)

$(BUILD_DIR)/%/Release/$(APP_NAME).app/Contents/MacOS/$(APP_NAME): $(CEF_DIR)/%/cmake/FindCEF.cmake $(SOURCES) Makefile
	cmake -S . -B $(BUILD_DIR)/$* -G "Unix Makefiles" \
		-DCMAKE_BUILD_TYPE=Release \
		-DPROJECT_ARCH=$(ARCH_$*) \
		-DCEF_ROOT=$(CURDIR)/$(CEF_DIR)/$* \
		-DAPP_NAME=$(APP_NAME) \
		-DAPP_URL=$(URL) \
		-DAPP_VERSION=$(VERSION)
	cmake --build $(BUILD_DIR)/$* --parallel $(shell sysctl -n hw.ncpu)
	touch $@

$(APP_BINARY): $(PLATFORM_APP_BINARIES) universal.sh $(ICNS)
	rm -rf $(APP)
	./universal.sh $(BUILD_DIR)/macosx64/Release/$(APP_NAME).app $(BUILD_DIR)/macosarm64/Release/$(APP_NAME).app $(APP)
	mkdir -p $(APP)/Contents/Resources
	cp $(ICNS) $(APP)/Contents/Resources/AppIcon.icns
	find $(APP)/Contents/Frameworks -name '*.dylib' -exec codesign --force --sign "$(SIGN_IDENTITY)" {} +
	codesign --force --sign "$(SIGN_IDENTITY)" "$(APP)/Contents/Frameworks/Chromium Embedded Framework.framework"
	for helper in $(APP)/Contents/Frameworks/*.app; do codesign --force --sign "$(SIGN_IDENTITY)" "$$helper"; done
	codesign --force --sign "$(SIGN_IDENTITY)" $(APP)

$(ICON_MASTER): icon.swift $(ICON_BACKGROUND) $(ICON_ARTWORK) Makefile
	mkdir -p $(@D)
	swift icon.swift $(ICON_BACKGROUND) $(ICON_BACKGROUND_CROP) $(ICON_BACKGROUND_BLUR) $(ICON_BORDER_WIDTH) $(ICON_ARTWORK) $(ICON_ARTWORK_SCALE) $(ICON_ARTWORK_CENTER_Y) $@

$(ICNS): $(ICON_MASTER)
	mkdir -p $(ICONSET)
	for size in $(ICON_SIZES); do \
		sips -z $$size $$size $< --out $(ICONSET)/icon_$${size}x$${size}.png > /dev/null; \
		sips -z $$((size * 2)) $$((size * 2)) $< --out $(ICONSET)/icon_$${size}x$${size}@2x.png > /dev/null; \
	done
	iconutil -c icns $(ICONSET) -o $@

zip: $(ZIP)

$(ZIP): $(APP_BINARY)
	ditto -c -k --keepParent $(APP) $@

install: $(INSTALLED_APP)

$(INSTALLED_APP): $(APP_BINARY)
	mkdir -p $(INSTALL_DIR)
	rm -rf $@
	ditto $(APP) $@

uninstall:
	rm -rf $(INSTALLED_APP)

bump:
	@version=$$(echo $(VERSION) | awk -F. -v part=$(PART) '\
		part == "major" { print $$1 + 1 ".0.0"; exit } \
		part == "minor" { print $$1 "." $$2 + 1 ".0"; exit } \
		part == "patch" { print $$1 "." $$2 "." $$3 + 1; exit } \
		{ exit 1 }') || { echo "expected PART=major, minor or patch, found $(PART)"; exit 1; }; \
	plutil -replace CFBundleShortVersionString -string $$version Info.plist; \
	echo "Version: $(VERSION) -> $$version"

test: test-webgl-gpu test-webgpu-gpu test-gpu-disk-cache-size test-cef-download test-display-gpu test-high-performance-gpu-switch test-architectures test-signature test-bluetooth-usage-description test-reload-game test-fullscreen test-window-state test-bump

test-display-gpu: $(APP_BINARY)
	@BURGHERR_PROFILE=$(CURDIR)/$(TEST_PROFILE) test/display-gpu.sh $(APP_BINARY) $(EXPECTED_DISPLAY_GPU)

test-high-performance-gpu-switch: $(APP_BINARY)
	@BURGHERR_PROFILE=$(CURDIR)/$(TEST_PROFILE) test/high-performance-gpu-switch.sh $(APP_BINARY)

test-architectures: $(APP_BINARY)
	@test/architectures.sh $(APP) "$(ARCHS)"

test-signature: $(APP_BINARY)
	@test/signature.sh $(APP) "$(SIGN_IDENTITY)"

test-bluetooth-usage-description: $(APP_BINARY)
	@test/bluetooth-usage-description.sh $(APP)

test-reload-game: $(APP_BINARY)
	@BURGHERR_PROFILE=$(CURDIR)/$(TEST_PROFILE) test/reload-game.sh $(APP_BINARY) View 'Reload Game' result:start
	@BURGHERR_PROFILE=$(CURDIR)/$(TEST_PROFILE) test/reload-game.sh $(APP_BINARY) Quality High 'result:joined $(HIGH_QUALITY)'
	@BURGHERR_PROFILE=$(CURDIR)/$(TEST_PROFILE) test/reload-game.sh $(APP_BINARY) Quality Medium 'result:joined $(MEDIUM_QUALITY)'
	@BURGHERR_PROFILE=$(CURDIR)/$(TEST_PROFILE) test/reload-game.sh $(APP_BINARY) Quality Low 'result:joined $(LOW_QUALITY)'

test-fullscreen: $(APP_BINARY)
	@BURGHERR_PROFILE=$(CURDIR)/$(TEST_PROFILE) test/fullscreen.sh $(APP_BINARY)

test-window-state: $(APP_BINARY)
	@BURGHERR_PROFILE=$(CURDIR)/$(WINDOW_STATE_PROFILE) test/window-state.sh $(APP_BINARY) $(APP_NAME)

test-bump:
	@test/bump.sh $(CURDIR)/Makefile $(CURDIR)/Info.plist

endif

$(CEF_DIR)/%.tar.bz2:
	mkdir -p $(@D)
	curl -fsSL -o $@.part "$(CEF_DOWNLOADS)/$(subst +,%2B,cef_binary_$(CEF_VERSION)_$*_minimal.tar.bz2)"
	echo "$(CEF_SHA1_$*)  $@.part" | $(SHA1_CHECK)
	mv $@.part $@

$(CEF_DIR)/%/cmake/FindCEF.cmake: $(CEF_DIR)/%.tar.bz2
	mkdir -p $(CEF_DIR)/$*
	tar -xjf $< -C $(CEF_DIR)/$* --strip-components=1
	touch $@

test-webgl-gpu: $(APP_BINARY)
	@BURGHERR_PROFILE=$(ROOT)/$(TEST_PROFILE) test/webgl-gpu.sh $(APP_BINARY) $(EXPECTED_GPU)

test-webgpu-gpu: $(APP_BINARY)
	@BURGHERR_PROFILE=$(ROOT)/$(TEST_PROFILE) test/webgpu-gpu.sh $(APP_BINARY) $(EXPECTED_GPU)

test-gpu-disk-cache-size: $(APP_BINARY)
	@BURGHERR_PROFILE=$(ROOT)/$(TEST_PROFILE) test/browser-switch.sh $(APP_BINARY) gpu-disk-cache-size-kb=$(GPU_DISK_CACHE_SIZE_KB)

test-cef-download:
	@$(MAKE) $(APP_BINARY) > /dev/null
	@! $(MAKE) -n -W src/burgherr_app.cc $(APP_BINARY) | grep -q '$(CEF_DOWNLOADS)' || { echo "expected a rebuild to reuse the CEF download"; exit 1; }
	@echo "CEF download: reused"

clean:
	rm -rf $(BUILD_DIR)
