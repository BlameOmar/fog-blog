# FogBlog

FogBlog is an experiment to write a cloud-native mini-blog.

## Project Goals

* Develop a scalable and easily deployable blog application.
* Develop a modern, responsive, and lightweight *website* for visitors.
* Develop a modern, responsive, webapp for bloggers and their staff.
* Respect visitors:
    * Do not provide any capability for tracking visitors.
    * Do not store cookies or other data on a visitor's device except to provide functionality that
      visitor has chosen to utilize.

## Feature Goals

* Support highlighted code blocks.
* Support recipe markup (schema in v1; recipe UI/presentation deferred post-v1).
* Support feed readers with [Atom] syndication.
* Support [ActivityPub].

[ActivityPub]:https://activitypub.rocks

[Atom]:https://en.wikipedia.org/wiki/Atom_(web_standard)

## Prerequisites

* **Swift 6.4.4** (pinned in `.swift-version`) on macOS 26+ or Linux
* **Container runtime** (Docker, OrbStack, Podman, or Apple Container) for building OCI images

## Development

Build the package:

```sh
swift build
```

Run the test suite:

```sh
swift test --parallel
```

Format and lint Swift sources:

```sh
swift format --recursive --in-place Sources Tests Package.swift
swift format lint --recursive --strict Sources Tests Package.swift
```

Build the OCI container image:

```sh
docker build -t fogblog:local .
```

## Documentation

* [Documentation Home](docs/index.md) — format conventions, system glance, and page index
* [System Overview](docs/architecture/overview.md) — system shape, technology choices, content/media/AP architecture, and v1 cut line
* [Design Hub](docs/design/index.md) — subsystem design briefs, UI drafts, and open questions
* [Glossary](docs/glossary.md) — shared vocabulary and status/scope markers

## License

FogBlog is licensed under the [Apache License, Version 2.0](LICENSE.md). See
[NOTICE.md](NOTICE.md) for copyright and attribution notices.
