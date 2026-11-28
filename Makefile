APP_NAME := Burgherr
URL := https://burgherrgame.com/app/3d.html
CHROME := /Applications/Google Chrome.app/Contents/MacOS/Google Chrome
BUILD_DIR := build
INSTALL_DIR := $(HOME)/Applications
VERSION := $(shell plutil -extract CFBundleShortVersionString raw Info.plist)
APP := $(BUILD_DIR)/$(APP_NAME).app
ZIP := $(BUILD_DIR)/$(APP_NAME)-$(VERSION).zip
LAUNCHER := $(APP)/Contents/MacOS/$(APP_NAME)
PLIST := $(APP)/Contents/Info.plist
HOLDER := $(APP)/Contents/MacOS/hold-discrete-gpu
ICON_MASTER := $(BUILD_DIR)/icon.png
ICONSET := $(BUILD_DIR)/AppIcon.iconset
ICNS := $(APP)/Contents/Resources/AppIcon.icns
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
ARCHS := arm64 x86_64
MACOS_MIN := 15.0

SUBSTITUTE = sed -e 's|@APP_NAME@|$(APP_NAME)|g' -e 's|@URL@|$(URL)|g' -e 's|@CHROME@|$(CHROME)|g'

.PHONY: all zip install uninstall test test-display-gpu test-webgl-gpu test-webgpu-gpu test-quit-confirmation test-architectures clean

all: $(LAUNCHER) $(HOLDER) $(PLIST) $(ICNS)

$(BUILD_DIR)/hold-discrete-gpu-%: hold-discrete-gpu.swift Makefile
	mkdir -p $(@D)
	swiftc -O -suppress-warnings -target $*-apple-macos$(MACOS_MIN) $< -o $@

$(HOLDER): $(ARCHS:%=$(BUILD_DIR)/hold-discrete-gpu-%)
	mkdir -p $(@D)
	lipo -create $^ -output $@

$(LAUNCHER): launcher.sh Makefile
	mkdir -p $(@D)
	$(SUBSTITUTE) $< > $@
	chmod +x $@

$(PLIST): Info.plist Makefile
	mkdir -p $(@D)
	$(SUBSTITUTE) $< > $@
	plutil -lint $@

$(ICON_MASTER): icon.swift $(ICON_BACKGROUND) $(ICON_ARTWORK) Makefile
	mkdir -p $(@D)
	swift icon.swift $(ICON_BACKGROUND) $(ICON_BACKGROUND_CROP) $(ICON_BACKGROUND_BLUR) $(ICON_BORDER_WIDTH) $(ICON_ARTWORK) $(ICON_ARTWORK_SCALE) $(ICON_ARTWORK_CENTER_Y) $@

$(ICNS): $(ICON_MASTER)
	mkdir -p $(ICONSET) $(@D)
	for size in $(ICON_SIZES); do \
		sips -z $$size $$size $< --out $(ICONSET)/icon_$${size}x$${size}.png > /dev/null; \
		sips -z $$((size * 2)) $$((size * 2)) $< --out $(ICONSET)/icon_$${size}x$${size}@2x.png > /dev/null; \
	done
	iconutil -c icns $(ICONSET) -o $@

zip: $(ZIP)

$(ZIP): $(LAUNCHER) $(HOLDER) $(PLIST) $(ICNS)
	ditto -c -k --keepParent $(APP) $@

install: $(INSTALLED_APP)

$(INSTALLED_APP): $(LAUNCHER) $(HOLDER) $(PLIST) $(ICNS)
	mkdir -p $(INSTALL_DIR)
	ditto $(APP) $@
	touch $@

uninstall:
	rm -rf $(INSTALLED_APP)

test: test-webgl-gpu test-webgpu-gpu test-display-gpu test-quit-confirmation test-architectures

test-display-gpu: $(LAUNCHER) $(HOLDER)
	@BURGHERR_PROFILE=$(CURDIR)/$(TEST_PROFILE) $(LAUNCHER) --headless=new about:blank > /dev/null 2>&1 & chrome=$$!; \
	sleep 5; \
	display=$$(system_profiler SPDisplaysDataType | awk '/Chipset Model/ {gpu = $$0} /Main Display/ {print gpu; exit}'); \
	kill $$chrome; wait $$chrome; sleep 2; \
	echo "Display GPU:$${display#*:}"; \
	case "$$display" in *"$(EXPECTED_GPU)"*) ;; *) echo "expected display on $(EXPECTED_GPU) GPU"; exit 1;; esac; \
	if pgrep -f $(HOLDER) > /dev/null; then echo "$(notdir $(HOLDER)) still running after Chrome exited"; exit 1; fi

test-webgl-gpu: $(LAUNCHER) $(HOLDER)
	@renderer=$$(BURGHERR_PROFILE=$(CURDIR)/$(TEST_PROFILE) $(LAUNCHER) --headless=new --dump-dom file://$(CURDIR)/test/renderer.html 2>/dev/null | sed 's/<[^>]*>//g' | grep .); \
	echo "WebGL renderer: $$renderer"; \
	case "$$renderer" in *"$(EXPECTED_GPU)"*) ;; *) echo "expected $(EXPECTED_GPU) GPU"; exit 1;; esac

test-webgpu-gpu: $(LAUNCHER) $(HOLDER)
	@adapter=$$(BURGHERR_PROFILE=$(CURDIR)/$(TEST_PROFILE) $(LAUNCHER) --headless=new --virtual-time-budget=5000 --dump-dom file://$(CURDIR)/test/webgpu-adapter.html 2>/dev/null | sed 's/<[^>]*>//g' | grep .); \
	echo "WebGPU adapter: $$adapter"; \
	case "$$adapter" in *"$(EXPECTED_GPU)"*) ;; *) echo "expected $(EXPECTED_GPU) GPU"; exit 1;; esac

test-quit-confirmation: $(LAUNCHER) $(HOLDER)
	@rm -f "$(TEST_PROFILE)/Local State"; \
	for profile in new existing; do \
		BURGHERR_PROFILE=$(CURDIR)/$(TEST_PROFILE) $(LAUNCHER) --headless=new --dump-dom about:blank > /dev/null 2>&1; \
		confirm=$$(plutil -extract browser.confirm_to_quit raw "$(TEST_PROFILE)/Local State"); \
		echo "Confirm to quit ($$profile profile): $$confirm"; \
		[ "$$confirm" = false ] || { echo "expected confirm to quit disabled"; exit 1; }; \
		plutil -remove browser "$(TEST_PROFILE)/Local State"; \
	done

test-architectures: $(HOLDER)
	@echo "$(notdir $(HOLDER)) architectures: $$(lipo -archs $<)"; \
	lipo $< -verify_arch $(ARCHS) || { echo "expected $(ARCHS)"; exit 1; }

clean:
	rm -rf $(BUILD_DIR)
