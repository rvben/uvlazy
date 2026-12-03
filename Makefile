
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
