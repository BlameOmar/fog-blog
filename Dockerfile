# syntax=docker/dockerfile:1

FROM swift:6.4.4-noble AS build

WORKDIR /build

COPY Package.swift Package.resolved* ./
RUN --mount=type=cache,target=/root/.cache/org.swift.swiftpm \
    swift package resolve

COPY Sources ./Sources
COPY Tests ./Tests

FROM build AS release

RUN --mount=type=cache,target=/root/.cache/org.swift.swiftpm \
    --mount=type=cache,target=/build/.build \
    swift build -c release --product fogblog \
    && mkdir -p /staging \
    && cp "$(swift build -c release --show-bin-path)/fogblog" /staging/fogblog

FROM swift:6.4.4-noble-slim AS runtime

RUN groupadd --system fogblog \
    && useradd --system --gid fogblog --no-create-home --shell /usr/sbin/nologin fogblog

COPY --from=release --chmod=0755 /staging/fogblog /usr/local/bin/fogblog

USER fogblog:fogblog

ENTRYPOINT ["/usr/local/bin/fogblog"]
