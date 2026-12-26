SHELL := /bin/sh
.PHONY: mac test run icon sample verify windows-check source
mac:
	./scripts/build-mac.sh
test:
	./scripts/blood pkg fetch
	./scripts/blood check
	./scripts/blood lint
	GIT_CONFIG_NOSYSTEM=1 GIT_CONFIG_GLOBAL=/dev/null BLOOD_NO_VERDICT_CACHE=1 ./scripts/blood test --engine native --show-output
run:
	./scripts/blood run
icon:
	mkdir -p .build/packaging/Switchyard.iconset
	swift scripts/icon.swift .build/packaging/Switchyard.iconset
	iconutil -c icns .build/packaging/Switchyard.iconset -o assets/Switchyard.icns
sample:
	./scripts/sample.sh
verify:
	./scripts/verify-mac.sh
source:
	./scripts/source.sh
windows-check:
	./scripts/check-windows.sh
