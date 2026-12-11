CORE := $(wildcard notebook/Core/*.HC)

.PHONY: notebook reference preview vm install push shot demo os-source clean

# The single file that goes into TempleOS.
notebook: | build
	python3 tools/assemble.py build/HolyNotebook.DD

# Train every task on the host with the exact same core code.
reference: build/reference
	build/reference

preview: reference
	python3 tools/png.py build/*.ppm

build/reference: host/Reference.c host/Shim.h $(CORE) | build
	cc -O2 -std=gnu11 -Wall -Wextra -Wno-unused-parameter -o $@ host/Reference.c -lm

# Virtual machine: install once, then run and push new builds into it.
install:
	tools/vm/qemu.sh install

vm:
	tools/vm/pack.sh
	tools/vm/qemu.sh

push:
	tools/vm/pack.sh
	python3 tools/vm/qmp.py push

shot: | build
	python3 tools/vm/qmp.py shot build/shot.png

# Play and record the demo scene in the running VM: build/demo.mp4.
demo: | build
	python3 tools/demo/demo.py

# TempleOS sources, the real API reference.
os-source: third_party/TempleOS

third_party/TempleOS:
	git clone --depth 1 https://github.com/cia-foundation/TempleOS $@

build:
	mkdir -p build

clean:
	rm -rf build
