GOTOOLS := \
	golang.org/x/tools/cmd/cover \

DIRS     ?= $(shell find . -name '*.go' | grep --invert-match 'vendor' | xargs -n 1 dirname | sort --unique)
PKG_NAME ?= sentry-echo

BFLAGS ?=
LFLAGS ?=
TFLAGS ?=

COVERAGE_PROFILE ?= coverage.out
JUNIT_REPORT ?= test-report-unit.junit.xml
GOTESTSUM_VERSION ?= v1.13.0

## default command
.DEFAULT_GOAL := help

.PHONY: clean
clean: ## Removes Go temporary build files build directory
	@echo "---> Cleaning"
	rm -rf ./vendor

.PHONY: enforce
enforce: ## Enforces code coverage
	@echo "---> Enforcing coverage"
	./scripts/coverage.sh $(COVERAGE_PROFILE)

.PHONY: html
html: ## Generates an HTML coverage report
	@echo "---> Generating HTML coverage report"
	go tool cover -html $(COVERAGE_PROFILE)

.PHONY: lint
lint: ## Runs all linters
	@echo "---> Linting"
	$(GOPATH)/bin/golangci-lint run

.PHONY: setup
setup: ## Installs all development dependencies
	@echo "--> Installing linter"
	go get -u -v $(GOTOOLS)
	curl -sSfL https://raw.githubusercontent.com/golangci/golangci-lint/master/install.sh | sh -s -- -b $(GOPATH)/bin v1.40.1

.PHONY: install
install: ## Installs dependencies
	@echo "---> Installing dependencies"
	go mod download

.PHONY: test
test: ## Runs all the tests and outputs the coverage report
	@echo "---> Testing"
	ENVIRONMENT=test go run gotest.tools/gotestsum@$(GOTESTSUM_VERSION) --format standard-quiet --junitfile $(JUNIT_REPORT) -- ./... -race -coverprofile $(COVERAGE_PROFILE) $(TFLAGS)

GCOV2LCOV_VERSION ?= v1.1.1
LCOV_PROFILE ?= coverage/lcov.info

.PHONY: coverage-lcov
coverage-lcov: ## Convert the coverage profile to LCOV (skips when the profile is absent)
	@if [ -f $(COVERAGE_PROFILE) ]; then \
		echo "---> Converting $(COVERAGE_PROFILE) to $(LCOV_PROFILE)" && \
		mkdir -p $(dir $(LCOV_PROFILE)) && \
		go run github.com/jandelgado/gcov2lcov@$(GCOV2LCOV_VERSION) -infile $(COVERAGE_PROFILE) -outfile $(LCOV_PROFILE); \
	else \
		echo "::warning::$(COVERAGE_PROFILE) not found; skipping LCOV conversion"; \
	fi

.PHONY: help
help:
	@grep -E '^[a-zA-Z_-]+:.*?## .*$$' $(MAKEFILE_LIST) | awk 'BEGIN {FS = ":.*?## "}; {printf "\033[36m%-30s\033[0m %s\n", $$1, $$2}'
