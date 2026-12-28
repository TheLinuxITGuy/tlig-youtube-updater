# TLIG YouTube Updater
#
#   make              build
#   make install      install for your user (~/.local, or ~/Applications on macOS)
#   make uninstall    remove it; your settings and backups are kept

APP    := tlig-yt-updater
BIN    := target/release/$(APP)
PREFIX ?= $(HOME)/.local
BUNDLE := $(HOME)/Applications/TLIG YouTube Updater.app

.PHONY: all test install uninstall

all:
	cargo build --release --locked

test:
	cargo test --locked

ifeq ($(shell uname -s),Darwin)

install: all
	mkdir -p "$(BUNDLE)/Contents/MacOS" "$(BUNDLE)/Contents/Resources"
	install -m755 $(BIN) "$(BUNDLE)/Contents/MacOS/$(APP)"
	install -m644 Info.plist "$(BUNDLE)/Contents/Info.plist"
	sips -z 256 256 -s format icns logo.png --out "$(BUNDLE)/Contents/Resources/$(APP).icns" >/dev/null
	codesign --force --sign - "$(BUNDLE)"

uninstall:
	rm -rf "$(BUNDLE)"

else

install: all
	install -Dm755 $(BIN) "$(PREFIX)/bin/$(APP)"
	install -Dm644 logo.png "$(PREFIX)/share/icons/hicolor/192x192/apps/$(APP).png"
	sed "s|@BINDIR@|$(PREFIX)/bin|g" $(APP).desktop | install -Dm644 /dev/stdin "$(PREFIX)/share/applications/$(APP).desktop"
	-@update-desktop-database -q "$(PREFIX)/share/applications" 2>/dev/null || true
	-@gtk-update-icon-cache -qtf "$(PREFIX)/share/icons/hicolor" 2>/dev/null || true

uninstall:
	rm -f "$(PREFIX)/bin/$(APP)" "$(PREFIX)/share/icons/hicolor/192x192/apps/$(APP).png" "$(PREFIX)/share/applications/$(APP).desktop"

endif
