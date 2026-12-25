# The minimum supported Rust version, as a rustup toolchain name.
MSRV = $(shell sed -n 's/^rust-version = "\([0-9]*\.[0-9]*\)"$$/\1.0/p' Cargo.toml)


.PHONY: prepare-dependency-ci
prepare-dependency-ci:
	pipx install --force uv==0.12.5

.PHONY: check
check:
	cargo fmt --check
	cargo clippy --locked --all-targets -- -D warnings
	cargo test --locked
	cargo build --locked
	UVLAZY_TEST_BINARY=target/debug/uvlazy PYTHONPATH=src uv run --no-project --python 3.11 python -m unittest discover -s tests -v

# The Python version the package tests run under.
PYTHON ?= 3.11

.PHONY: lint
lint:
	cargo fmt --check
	cargo clippy --locked --all-targets -- -D warnings
	uvx ruff check src tests scripts examples
	uvx ruff format --check src tests scripts examples

# Package the crate, install it through Cargo and test that executable offline.
.PHONY: cargo-package-test
cargo-package-test:
	uv python install $(PYTHON)
	cargo package --locked
	cargo install --path . --locked --root .uvlazy/cargo-test
	UVLAZY_TEST_BINARY=.uvlazy/cargo-test/bin/uvlazy PYTHONPATH=src uv run --no-project --python $(PYTHON) python -m unittest discover -s tests -v

# Build a wheel from the source distribution, install it and test the PyPI
# executable offline.
.PHONY: wheel-test
wheel-test:
	uvx maturin==1.14.1 sdist --out dist
	mkdir -p .uvlazy/sdist
	tar -xzf dist/*.tar.gz -C .uvlazy/sdist
	uvx maturin==1.14.1 build --release --locked --out dist \
		--manifest-path .uvlazy/sdist/uvlazy-*/Cargo.toml
	uv venv --python $(PYTHON) .uvlazy/wheel-test
	uv pip install --python .uvlazy/wheel-test/bin/python --no-index dist/*.whl
	UVLAZY_TEST_BINARY=.uvlazy/wheel-test/bin/uvlazy PYTHONPATH=src .uvlazy/wheel-test/bin/python -m unittest discover -s tests -v

# Check that the crate builds on the declared minimum supported Rust version.
.PHONY: msrv
msrv:
	cargo +$(MSRV) check --locked --all-targets
