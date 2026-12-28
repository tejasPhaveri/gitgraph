SHELL := /bin/sh
ARCH ?= amd64
LIMIT ?= 90
.PHONY: mac ubuntu test run tui tui-test icon sample verify windows-check source
mac:
	./scripts/build-mac.sh
ubuntu:
	docker build --platform=linux/$(ARCH) --build-arg LIMIT=$(LIMIT) --file scripts/ubuntu.Dockerfile --output type=local,dest=dist .
test:
	./scripts/blood pkg fetch
	./scripts/blood check
	./scripts/blood lint
	GIT_CONFIG_NOSYSTEM=1 GIT_CONFIG_GLOBAL=/dev/null BLOOD_NO_VERDICT_CACHE=1 ./scripts/blood test --engine native --show-output
run:
	./scripts/blood run
tui:
	./scripts/tui.sh build dal_gitgraph.main -o "$(CURDIR)/.build/tui-dev"
	./.build/tui-dev
tui-test:
	./scripts/tui.sh pkg fetch
	./scripts/tui.sh check
	./scripts/tui.sh lint
	GIT_CONFIG_NOSYSTEM=1 GIT_CONFIG_GLOBAL=/dev/null BLOOD_NO_VERDICT_CACHE=1 ./scripts/tui.sh test --engine native --show-output
icon:
	mkdir -p .build/packaging/DAL-gitgraph.iconset
	swift scripts/icon.swift .build/packaging/DAL-gitgraph.iconset
	iconutil -c icns .build/packaging/DAL-gitgraph.iconset -o assets/DAL-gitgraph.icns
	cp .build/packaging/DAL-gitgraph.iconset/icon_256x256.png assets/DAL-gitgraph.png
sample:
	./scripts/sample.sh
verify:
	./scripts/verify-mac.sh
source:
	./scripts/source.sh
windows-check:
	./scripts/check-windows.sh
