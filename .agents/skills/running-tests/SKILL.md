---
name: running-tests
description: Use when running the Swift package test suite, verifying Linux test runs in a container, or collecting test code coverage. Covers parallel test execution, coverage flags, and reusing the Dockerfile build stage as the Linux test runner image via Docker or Apple Container.
---

# Running Tests

Use SwiftPM's test runner with parallel execution enabled.

## Commands

Run the full test suite in parallel:

```sh
swift test --parallel
```

Run the full test suite with code coverage enabled:

```sh
swift test --parallel --enable-code-coverage
```

## Running Tests in a Linux Container

Reuse the `build` stage from `Dockerfile` as the Linux test runner image so tests use the exact
same Swift toolchain, system dependencies, and resolved SwiftPM graph as container builds without
compiling the release binary or overwriting the host `.build/` directory.

### Docker and compatible runtimes (OrbStack, Podman, etc.)

Build the `build` stage image and run the test suite:

```sh
docker build --target build -t fogblog:build .
docker run --rm fogblog:build swift test --parallel
```

With code coverage enabled:

```sh
docker run --rm fogblog:build swift test --parallel --enable-code-coverage
```

To reuse compiled Linux debug artifacts across runs, mount a named volume over `/build/.build`:

```sh
docker run --rm \
  -v fogblog-linux-test-build:/build/.build \
  fogblog:build \
  swift test --parallel
```

### Apple Container

```sh
container build --target build --tag fogblog:build --file Dockerfile .
container run --rm fogblog:build swift test --parallel
```
