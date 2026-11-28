APP_NAME := Burgherr
URL := https://burgherrgame.com/app/3d.html
BUILD_DIR := build
INSTALL_DIR := $(HOME)/Applications
VERSION := $(shell plutil -extract CFBundleShortVersionString raw Info.plist)
APP := $(BUILD_DIR)/$(APP_NAME).app
APP_BINARY := $(APP)/Contents/MacOS/$(APP_NAME)
ZIP := $(BUILD_DIR)/$(APP_NAME)-$(VERSION).zip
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
TEST_PROFILE := $(BUILD_DIR)/test-profile
EXPECTED_GPU := AMD
SIGN_IDENTITY ?= -
ARCHS := arm64 x86_64
PLATFORMS := macosarm64 macosx64
ARCH_macosarm64 := arm64
ARCH_macosx64 := x86_64
CEF_VERSION := 158.0.6+g23f1736+chromium-158.0.8127.89
CEF_SHA1_macosarm64 := 63faae7ccd6a497430c06d26b17c4cac20dca387
CEF_SHA1_macosx64 := 49f270a76788af4ff8d5d6de05b1adf22377108c
CEF_DOWNLOADS := https://cef-builds.spotifycdn.com
CEF_DIR := $(BUILD_DIR)/cef/$(CEF_VERSION)
SOURCES := CMakeLists.txt Info.plist helper-Info.plist $(wildcard src/*.h src/*.cc src/mac/*)
PLATFORM_APP_BINARIES := $(PLATFORMS:%=$(BUILD_DIR)/%/Release/$(APP_NAME).app/Contents/MacOS/$(APP_NAME))

.PHONY: all zip install uninstall test test-display-gpu test-webgl-gpu test-webgpu-gpu test-architectures test-signature test-bluetooth-usage-description test-reload-game test-fullscreen clean

all: $(APP_BINARY)

$(CEF_DIR)/%.tar.bz2:
	mkdir -p $(@D)
	curl -fsSL -o $@.part "$(CEF_DOWNLOADS)/$(subst +,%2B,cef_binary_$(CEF_VERSION)_$*_minimal.tar.bz2)"
	echo "$(CEF_SHA1_$*)  $@.part" | shasum -a 1 -c -
	mv $@.part $@

$(CEF_DIR)/%/cmake/FindCEF.cmake: $(CEF_DIR)/%.tar.bz2
	mkdir -p $(CEF_DIR)/$*
	tar -xjf $< -C $(CEF_DIR)/$* --strip-components=1
	touch $@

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

test: test-webgl-gpu test-webgpu-gpu test-display-gpu test-architectures test-signature test-bluetooth-usage-description test-reload-game test-fullscreen

test-display-gpu: $(APP_BINARY)
	@BURGHERR_PROFILE=$(CURDIR)/$(TEST_PROFILE) $(APP_BINARY) --url=about:blank > /dev/null 2>&1 & app=$$!; \
	sleep 5; \
	display=$$(system_profiler SPDisplaysDataType | awk '/Chipset Model/ {gpu = $$0} /Main Display/ {print gpu; exit}'); \
	kill $$app; wait $$app; \
	echo "Display GPU:$${display#*:}"; \
	case "$$display" in *"$(EXPECTED_GPU)"*) ;; *) echo "expected display on $(EXPECTED_GPU) GPU"; exit 1;; esac

test-webgl-gpu: $(APP_BINARY)
	@renderer=$$(BURGHERR_PROFILE=$(CURDIR)/$(TEST_PROFILE) test/page-title.sh $(APP_BINARY) file://$(CURDIR)/test/renderer.html); \
	echo "WebGL renderer: $$renderer"; \
	case "$$renderer" in *"$(EXPECTED_GPU)"*) ;; *) echo "expected $(EXPECTED_GPU) GPU"; exit 1;; esac

test-webgpu-gpu: $(APP_BINARY)
	@adapter=$$(BURGHERR_PROFILE=$(CURDIR)/$(TEST_PROFILE) test/page-title.sh $(APP_BINARY) file://$(CURDIR)/test/webgpu-adapter.html); \
	echo "WebGPU adapter: $$adapter"; \
	case "$$adapter" in *"$(EXPECTED_GPU)"*) ;; *) echo "expected $(EXPECTED_GPU) GPU"; exit 1;; esac

test-architectures: $(APP_BINARY)
	@thin=$$(find $(APP) -type f -exec sh -c 'for file; do lipo -info "$$file" > /dev/null 2>&1 && ! lipo "$$file" -verify_arch $(ARCHS) && echo "$$file: $$(lipo -archs "$$file")"; done; true' _ {} +); \
	[ -z "$$thin" ] || { echo "$$thin"; echo "expected $(ARCHS)"; exit 1; }; \
	echo "Mach-O architectures: $(ARCHS)"

test-signature: $(APP_BINARY)
	@codesign --verify --deep --strict $(APP) && echo "Signature: valid"
	@authority=$$(codesign -dvv $(APP) 2>&1 | sed -n 's/^Authority=//p' | head -1); \
	[ "$(SIGN_IDENTITY)" = - ] || [ -n "$$authority" ] || { echo "expected signature by $(SIGN_IDENTITY), found ad-hoc"; exit 1; }; \
	echo "Signature authority: $${authority:-ad-hoc}"

test-bluetooth-usage-description: $(APP_BINARY)
	@description=$$(plutil -extract NSBluetoothAlwaysUsageDescription raw $(APP)/Contents/Info.plist) || { echo "expected NSBluetoothAlwaysUsageDescription, macOS kills the app when Chromium reads Bluetooth devices"; exit 1; }; \
	echo "Bluetooth usage description: $$description"

test-reload-game: $(APP_BINARY)
	@page=$$(BURGHERR_PROFILE=$(CURDIR)/$(TEST_PROFILE) test/reload-game.sh $(APP_BINARY) file://$(CURDIR)/test/start.html) || exit 1; \
	echo "Reload Game: $$page"

test-fullscreen: $(APP_BINARY)
	@result=$$(BURGHERR_PROFILE=$(CURDIR)/$(TEST_PROFILE) test/fullscreen.sh $(APP_BINARY) file://$(CURDIR)/test/fullscreen.html) || exit 1; \
	echo "Fullscreen: $$result"

clean:
	rm -rf $(BUILD_DIR)
