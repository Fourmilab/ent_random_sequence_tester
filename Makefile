
#   Unix make file for random test program

VERSION = 1.4

CC = gcc
CFLAGS = -O3 -std=c99 -Wall -Wextra -Wpedantic
CPPFLAGS += -D_XOPEN_SOURCE=700 -DVERSION=\"$(VERSION)\"

BUILD_DIR = build
PROGRAM = $(BUILD_DIR)/ent
OBJECT_NAMES = ent.o iso8859.o randtest.o chisq.o
OBJECTS = $(addprefix $(BUILD_DIR)/,$(OBJECT_NAMES))
SOURCES = $(addprefix src/,$(OBJECT_NAMES:.o=.c))

CLANG_TIDY ?= clang-tidy
CPPCHECK ?= cppcheck

.PHONY: ent
ent: $(PROGRAM)

$(PROGRAM): $(OBJECTS)
	cd $(BUILD_DIR) && $(CC) $(CFLAGS) $(OBJECT_NAMES) -o ent -lm

$(BUILD_DIR)/%.o: src/%.c | $(BUILD_DIR)
	$(CC) $(CFLAGS) $(CPPFLAGS) -c -o $@ $<

$(BUILD_DIR):
	mkdir -p $@

$(BUILD_DIR)/ent.o: src/iso8859.h src/randtest.h
$(BUILD_DIR)/iso8859.o: src/iso8859.h
$(BUILD_DIR)/randtest.o: src/randtest.h

DISTFILES = Makefile ent.sha256 src/ent.c src/ent.html src/entest.mas \
		src/iso8859.c src/iso8859.h src/randtest.c src/randtest.h \
		src/chisq.c src/figures

DISTNAME = ent-$(VERSION)

dist:
	rm -rf $(DISTNAME)
	mkdir -p $(DISTNAME)/src
	cp -pr $(filter-out src/%,$(DISTFILES)) $(DISTNAME)
	cp -pr $(filter src/%,$(DISTFILES)) $(DISTNAME)/src
	tar cfvz $(DISTNAME).tar.gz $(DISTNAME)
	rm -rf $(DISTNAME)

zip:
	rm -f random.zip
	zip -pr random.zip $(DISTFILES)

TESTFILE = src/figures/entitle.png

.PHONY: dist zip check verify-checksum lint lint-clang-tidy lint-cppcheck clean help

help:
	@printf '%s\n' \
		'make                 Build build/ent (default)' \
		'make ent             Build build/ent' \
		'make check           Run the regression tests' \
		'make verify-checksum Compare build/ent with the baseline SHA-256' \
		'make lint            Run clang-tidy and cppcheck' \
		'make lint-clang-tidy Run Clang static analysis and bug-prone checks' \
		'make lint-cppcheck   Run cppcheck on the C sources' \
		'make dist            Create the source tar.gz archive' \
		'make zip             Create the random.zip source archive' \
		'make clean           Remove generated files and the empty build directory' \
		'make help            List available targets'

verify-checksum: $(PROGRAM)
	@cd $(BUILD_DIR) && if command -v sha256sum >/dev/null 2>&1; then \
		sha256sum -c ../ent.sha256; \
	else \
		shasum -a 256 -c ../ent.sha256; \
	fi

check: $(PROGRAM)
	./$(PROGRAM) $(TESTFILE) >$(BUILD_DIR)/entest.bak
	./$(PROGRAM) -c $(TESTFILE) >>$(BUILD_DIR)/entest.bak
	./$(PROGRAM) -fc $(TESTFILE) >>$(BUILD_DIR)/entest.bak
	./$(PROGRAM) -b $(TESTFILE) >>$(BUILD_DIR)/entest.bak
	./$(PROGRAM) -bc $(TESTFILE) >>$(BUILD_DIR)/entest.bak
	./$(PROGRAM) -t $(TESTFILE) >>$(BUILD_DIR)/entest.bak
	./$(PROGRAM) -ct $(TESTFILE) >>$(BUILD_DIR)/entest.bak
	./$(PROGRAM) -ft $(TESTFILE) >>$(BUILD_DIR)/entest.bak
	./$(PROGRAM) -bt $(TESTFILE) >>$(BUILD_DIR)/entest.bak
	./$(PROGRAM) -bct $(TESTFILE) >>$(BUILD_DIR)/entest.bak
	@status=0; diff src/entest.mas $(BUILD_DIR)/entest.bak || status=$$?; \
		rm -f $(BUILD_DIR)/entest.bak || exit $$?; \
		if [ "$$status" -ne 0 ]; then \
			echo '** ent: Regression test failed. **' >&2; \
			exit "$$status"; \
		fi; \
		echo 'All tests passed.'

lint:
	$(MAKE) -k lint-clang-tidy lint-cppcheck

lint-clang-tidy:
	$(CLANG_TIDY) --quiet --checks='-*,clang-analyzer-*,bugprone-assignment-in-if-condition,bugprone-macro-parentheses,bugprone-sizeof-expression' --warnings-as-errors='*' \
		$(SOURCES) -- $(CFLAGS) $(CPPFLAGS)

lint-cppcheck:
	$(CPPCHECK) --std=c99 --enable=warning,performance,portability --error-exitcode=1 \
		$(CPPFLAGS) $(SOURCES)

clean:
	rm -f $(OBJECTS) $(PROGRAM) $(BUILD_DIR)/entest.bak \
		$(OBJECT_NAMES) ent $(addprefix src/,$(OBJECT_NAMES)) src/ent \
		$(DISTNAME) $(DISTNAME).tar.gz random.zip
	@rmdir "$(BUILD_DIR)" 2>/dev/null || true

