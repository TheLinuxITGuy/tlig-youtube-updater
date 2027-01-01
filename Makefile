# TLIG YouTube Updater
#
#   make              build
#   make install      install for your user (~/.local, or ~/Applications on macOS)
#   make uninstall    remove it; your settings and backups are kept
#   make test
#   make lint

APP    := tlig-yt-updater
BIN    := build/$(APP)
PREFIX ?= $(HOME)/.local
SHARE  := $(PREFIX)/share/$(APP)
ICON   := $(PREFIX)/share/icons/hicolor/192x192/apps/$(APP).png
BUNDLE := $(HOME)/Applications/TLIG YouTube Updater.app

# The Blood compiler and the Clang that finds wgpu-native. By default they are
# downloaded into .toolchain (see scripts/toolchain.sh); set both to use your own.
TOOLCHAIN := $(CURDIR)/.toolchain
BLOOD ?= $(TOOLCHAIN)/blood/blood
CLANG ?= $(TOOLCHAIN)/bin/clang
RUN_BLOOD = BLOOD_TOOLCHAIN=local BLOOD_CC='$(CLANG)' '$(BLOOD)'

.PHONY: all toolchain test lint install uninstall clean distclean

all: toolchain
	@mkdir -p build
	$(RUN_BLOOD) build -o $(BIN)

toolchain:
ifeq ($(BLOOD),$(TOOLCHAIN)/blood/blood)
	@scripts/toolchain.sh '$(TOOLCHAIN)'
endif

test: toolchain
	$(RUN_BLOOD) test

lint: toolchain
	$(RUN_BLOOD) check
	$(RUN_BLOOD) lint

ifeq ($(shell uname -s),Darwin)

install: all
	rm -rf "$(BUNDLE)"
	mkdir -p "$(BUNDLE)/Contents/MacOS" "$(BUNDLE)/Contents/Resources/fonts"
	install -m755 $(BIN) "$(BUNDLE)/Contents/MacOS/$(APP)"
	install -m644 Info.plist "$(BUNDLE)/Contents/Info.plist"
	install -m644 assets/logo.png "$(BUNDLE)/Contents/Resources/logo.png"
	install -m644 assets/fonts/* "$(BUNDLE)/Contents/Resources/fonts"
	sips -z 256 256 -s format icns assets/logo.png --out "$(BUNDLE)/Contents/Resources/$(APP).icns" >/dev/null
	codesign --force --sign - "$(BUNDLE)"

uninstall:
	rm -rf "$(BUNDLE)"

else

install: all
	install -Dm755 $(BIN) "$(PREFIX)/bin/$(APP)"
	install -d "$(SHARE)/fonts"
	install -m644 assets/logo.png "$(SHARE)"
	install -m644 assets/fonts/* "$(SHARE)/fonts"
	install -Dm644 assets/logo.png "$(ICON)"
	sed "s|@BINDIR@|$(PREFIX)/bin|g; s|@ICON@|$(ICON)|g" $(APP).desktop | install -Dm644 /dev/stdin "$(PREFIX)/share/applications/$(APP).desktop"
	-@update-desktop-database -q "$(PREFIX)/share/applications" 2>/dev/null || true
	-@gtk-update-icon-cache -qtf "$(PREFIX)/share/icons/hicolor" 2>/dev/null || true

uninstall:
	rm -rf "$(SHARE)"
	rm -f "$(PREFIX)/bin/$(APP)" "$(ICON)" "$(PREFIX)/share/applications/$(APP).desktop"

endif

clean:
	rm -rf build

distclean: clean
	rm -rf .toolchain
