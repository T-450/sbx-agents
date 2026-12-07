# Fetches one GitHub Copilot CLI release (stable or prerelease) and verifies it against the
# release's SHA256SUMS. The final stage holds only the binary, under a path no other kit owns.
FROM debian:trixie-slim AS build
ARG COPILOT_VERSION
ARG TARGETARCH
RUN apt-get update && apt-get install -y --no-install-recommends curl ca-certificates
WORKDIR /dl
RUN case "$TARGETARCH" in \
      amd64) arch=x64 ;; \
      arm64) arch=arm64 ;; \
      *) echo "unsupported TARGETARCH: $TARGETARCH" >&2; exit 1 ;; \
    esac \
    && base="https://github.com/github/copilot-cli/releases/download/v${COPILOT_VERSION}" \
    && tarball="copilot-linux-${arch}.tar.gz" \
    && curl -fsSLO "$base/$tarball" \
    && curl -fsSLO "$base/SHA256SUMS.txt" \
    && grep " $tarball\$" SHA256SUMS.txt | sha256sum -c - \
    && mkdir -p /out/opt/sbx-agents/copilot \
    && tar -xzf "$tarball" -C /out/opt/sbx-agents/copilot \
    && /out/opt/sbx-agents/copilot/copilot --version | grep -Fw "$COPILOT_VERSION"

FROM scratch
COPY --from=build /out/ /
