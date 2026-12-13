---
name: building-fog-blog
description: Use when building fog-blog from source, compiling Swift targets, or building OCI container images. Covers SwiftPM build commands, target selection, Docker/OrbStack/Podman/Buildx, and Apple Container image builds.
---

# Building FogBlog

## Swift Package

Prefer building the entire package rather than a single target unless iterating on an isolated target makes it necessary.

Build the entire project:

```sh
swift build --quiet
```

Build a specific target:

```sh
swift build --quiet --target <target>
```

## OCI Container Image

The repository root `Dockerfile` performs a multi-stage build using `swift:6.4.4-noble` (matching `.swift-version`) to compile the release `fogblog` binary and `swift:6.4.4-noble-slim` for the unprivileged runtime image (`fogblog` user, entrypoint `/usr/local/bin/fogblog`). `Tests/` is included in the build context so SwiftPM validates the package manifest without overlapping-source errors, while `.dockerignore` excludes `.git`, `.agents`, `.build`, `docs`, and `tools`.

### Docker and compatible runtimes (OrbStack, Podman, etc.)

Build a local image for the current host architecture:

```sh
docker build -t fogblog:local .
```

Build a multi-architecture image with Buildx (requires a `docker-container` builder and `--push` or a registry target):

```sh
docker buildx build \
  --platform linux/amd64,linux/arm64 \
  -t <registry>/fogblog:<tag> \
  --push \
  .
```

### Apple Container

Ensure Apple Container system services are running (`container system start`).

Build a local image for the current host architecture:

```sh
container build --tag fogblog:local --file Dockerfile .
```

Build and publish a multi-architecture image:

```sh
container build \
  --platform linux/arm64 \
  --platform linux/amd64 \
  --tag <registry>/fogblog:<tag> \
  --file Dockerfile \
  .

container image push <registry>/fogblog:<tag>
```
