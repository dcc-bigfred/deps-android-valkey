# Cross-build Valkey for Android arm64-v8a.
#
#   make android   — build dist/arm64-v8a/libvalkey-server.so
#   make clean     — remove dist/

VERSION     := $(shell tr -d '[:space:]' < VERSION)
DIST_DIR    := dist/arm64-v8a
VALKEY_SO   := $(DIST_DIR)/libvalkey-server.so

.PHONY: help android clean

help:
	@echo "Targets:"
	@echo "  make android   Build $(VALKEY_SO) (Valkey $(VERSION))"
	@echo "  make clean     Remove dist/"

android: $(VALKEY_SO)

$(VALKEY_SO):
	VALKEY_VERSION="$(VERSION)" ./scripts/build-android.sh "$@"

clean:
	rm -rf dist
