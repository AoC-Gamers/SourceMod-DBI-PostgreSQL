.PHONY: deps-exts-linux build-exts-linux package-exts-linux release-linux validate-artifact-linux
deps-exts-linux:
	bash scripts/deps/linux.sh
	docker build -t sm-pgsql-x86:bookworm -f scripts/build/Dockerfile scripts/build
build-exts-linux: deps-exts-linux
	docker run --rm --user "$(shell id -u):$(shell id -g)" -v "$(CURDIR):/src" sm-pgsql-x86:bookworm bash scripts/build/linux.sh
package-exts-linux:
	python3 scripts/package/artifact.py pack
validate-artifact-linux:
	python3 scripts/package/artifact.py verify
release-linux: build-exts-linux
	$(MAKE) package-exts-linux
	$(MAKE) validate-artifact-linux
