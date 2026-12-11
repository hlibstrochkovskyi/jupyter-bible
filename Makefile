CORE := $(wildcard notebook/Core/*.HC)

.PHONY: notebook reference preview clean

notebook: | build
	python3 tools/assemble.py build/HolyNotebook.HC

build/reference: host/Reference.c host/Shim.h $(CORE) | build
	cc -O2 -std=gnu11 -Wall -Wextra -Wno-unused-parameter -o $@ host/Reference.c -lm

reference: build/reference
	build/reference

preview: reference
	python3 tools/png.py build/*.ppm

build:
	mkdir -p build

clean:
	rm -rf build
