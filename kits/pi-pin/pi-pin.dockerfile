# Fetches one Pi coding agent release and verifies it against the release's SHA256SUMS. The
# final stage holds only the unpacked release (binary plus its assets), under a path no other
# kit owns.
FROM debian:trixie-slim AS build
ARG PI_VERSION
ARG TARGETARCH
RUN apt-get update && apt-get install -y --no-install-recommends curl ca-certificates
WORKDIR /dl
RUN case "$TARGETARCH" in \
      amd64) arch=x64 ;; \
      arm64) arch=arm64 ;; \
      *) echo "unsupported TARGETARCH: $TARGETARCH" >&2; exit 1 ;; \
    esac \
    && base="https://github.com/earendil-works/pi/releases/download/v${PI_VERSION}" \
    && tarball="pi-linux-${arch}.tar.gz" \
    && curl -fsSLO "$base/$tarball" \
    && curl -fsSLO "$base/SHA256SUMS" \
    && grep "  $tarball\$" SHA256SUMS | sha256sum -c - \
    && mkdir -p /out/opt/sbx-agents/pi \
    && tar -xzf "$tarball" -C /out/opt/sbx-agents/pi --strip-components=1 \
    && /out/opt/sbx-agents/pi/pi --version | grep -Fw "$PI_VERSION"

FROM scratch
COPY --from=build /out/ /
