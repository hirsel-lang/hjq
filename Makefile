HIRSEL ?= hirsel
HJ := target/bin/hjq
JQ := 34f7186b86743a083a589741b6cea95293524108
KJQ := c1f2f1859c15979fc8193bcdf9fef9bfb0025665
RUN := python3 -B target/kjq/tools/conformance --jobs 4 --list --show 0
.DELETE_ON_ERROR:
.PHONY: build upstream values strict compare

build:
	mkdir -p target/bin
	$(HIRSEL) build . --release --grant Stdin --grant Stdout --grant Stderr --dir . -o $(HJ)

target/jq.src.tgz:
	mkdir -p target
	curl -fsSL https://codeload.github.com/jqlang/jq/tar.gz/$(JQ) -o $@
target/kjq.src.tgz:
	mkdir -p target
	curl -fsSL https://codeload.github.com/kovalang-org/kjq/tar.gz/$(KJQ) -o $@
target/bin/jq:
	mkdir -p target/bin
	curl -fsSL https://github.com/jqlang/jq/releases/download/jq-1.8.2/jq-linux-amd64 -o $@
target/kjq.tar.gz:
	mkdir -p target
	curl -fsSL https://github.com/kovalang-org/kjq/releases/download/v0.1.1/kjq-0.1.1-linux-x86_64.tar.gz -o $@

upstream: target/jq.src.tgz target/kjq.src.tgz target/bin/jq target/kjq.tar.gz
	cd target && sha256sum -c ../tests/upstream.sha256
	mkdir -p target/kjq/upstream/jq target/results
	tar -xzf target/jq.src.tgz --strip-components=1 -C target/kjq/upstream/jq jq-$(JQ)/tests
	tar -xzf target/kjq.src.tgz --strip-components=1 -C target/kjq kjq-$(KJQ)/tools
	tar -xzf target/kjq.tar.gz --strip-components=1 -C target/bin kjq-0.1.1-linux-x86_64/kjq
	chmod +x target/bin/jq
	ln -sf ../../../bin/jq target/kjq/upstream/jq/jq

values: build upstream
	$(RUN) --values "$(abspath $(HJ))"

strict: build upstream
	$(RUN) --no-known "$(abspath $(HJ))"

compare: build upstream
	@set -eu; failed=0; for engine in jq kjq hjq; do \
	  for mode in values strict; do \
	    if [ "$$mode" = values ]; then flag=--values; total=879; else flag=--no-known; total=881; fi; \
	    log="target/results/$$engine.$$mode"; \
	    $(RUN) $$flag "$(abspath target/bin)/$$engine" > "$$log" 2>&1 || failed=1; \
	    printf '%-5s %-7s ' "$$engine" "$$mode"; tail -1 "$$log"; \
	    grep -qx "total: $$total of $$total pass" "$$log" || failed=1; \
	  done; \
	done; exit $$failed
