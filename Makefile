# Copyright (C) 2026 Robert Amstadt
# SPDX-License-Identifier: GPL-3.0-only

# Native (host) build of the Gated DS1, for testing on the development
# machine. The build that ships to the MOD device is ./build-mod.sh - it
# cross-compiles with the LoopPad rootfs toolchain and packages a tarball.
#
#   make            native bundle in gated_ds1.lv2/
#   make test       run the DSP unit tests (noise gate + upstream's)
#   make verify     load the native bundle with lilv and check it
#   make install    copy the bundle to ~/.lv2
#   make images     regenerate the modgui screenshot and thumbnail
#   make clean
#
# The DSP opens with #![feature(portable_simd)], so it needs nightly Rust. The
# toolchain is the one LoopPad_Unified/plugins/build-plugins.sh bootstraps for the
# dm-* plugins; nothing is installed into ~/.rustup or ~/.cargo.

LOOPPAD_ROOT ?= $(HOME)/Sources/LoopPad_Unified
RUST_HOME = $(LOOPPAD_ROOT)/plugins/build/rust
RUST_TOOLCHAIN = nightly-2026-08-08

export RUSTUP_HOME = $(RUST_HOME)/rustup
export CARGO_HOME = $(RUST_HOME)/cargo
export CARGO_TARGET_DIR = $(CURDIR)/build-test/target
CARGO = $(CARGO_HOME)/bin/cargo +$(RUST_TOOLCHAIN)

BUNDLE = gated_ds1.lv2
PLUGIN = libgated_ds1.so
ARTIFACT = $(CARGO_TARGET_DIR)/release/$(PLUGIN)
TTL = manifest.ttl gated_ds1.ttl modgui.ttl

all: $(BUNDLE)

# cargo tracks its own dependencies, so always ask it.
$(ARTIFACT): FORCE
	$(CARGO) build --release --locked --offline --manifest-path lv2/Cargo.toml

$(BUNDLE): $(ARTIFACT) $(TTL) modgui
	rm -rf $(BUNDLE)
	mkdir -p $(BUNDLE)
	cp $(ARTIFACT) $(TTL) $(BUNDLE)
	cp -r modgui $(BUNDLE)/

# Upstream's tone::bilinear_transform test compares f32 coefficients with
# assert_eq! and fails on the last bit with this toolchain - it fails the same
# way on unmodified dm-DS1 at the pinned commit, so it is skipped rather than
# "fixed" in a file that is otherwise upstream's.
test:
	$(CARGO) test --offline --manifest-path ds1/Cargo.toml -- \
		--skip tone::bilinear_transform::tests::bilinear_transform_should_be_correct

images:
	python3 tools/make-modgui-images.py

# build-mod.sh runs the same check against the cross-built bundle.
verify: $(BUNDLE)
	python3 tools/verify-bundle.py $(BUNDLE)

install: $(BUNDLE)
	mkdir -p $(HOME)/.lv2
	cp -r $(BUNDLE) $(HOME)/.lv2/

clean:
	rm -rf $(BUNDLE) build-test

.PHONY: all test images verify install clean FORCE
