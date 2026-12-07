# The agent layer for Copilot: instructions, custom agents and hooks (layer/), plus the runtime its
# guard hook needs. Node and cc-safety-net live under /opt/sbx-agents, off PATH, so the project's own
# Node (if any) is never shadowed. Node needs libatomic, which the sandbox base lacks: it ships in
# node/lib and only the hook's node sees it (LD_LIBRARY_PATH). Both downloads are checked against
# their published digests.
FROM debian:trixie-slim AS build
ARG NODE_VERSION
ARG CCSN_VERSION
ARG CCSN_INTEGRITY
ARG TARGETARCH
RUN apt-get update && apt-get install -y --no-install-recommends curl ca-certificates xz-utils libatomic1
WORKDIR /dl
RUN case "$TARGETARCH" in \
      amd64) arch=x64 ;; \
      arm64) arch=arm64 ;; \
      *) echo "unsupported TARGETARCH: $TARGETARCH" >&2; exit 1 ;; \
    esac \
    && base="https://nodejs.org/dist/v${NODE_VERSION}" \
    && tarball="node-v${NODE_VERSION}-linux-${arch}.tar.xz" \
    && curl -fsSLO "$base/$tarball" \
    && curl -fsSLO "$base/SHASUMS256.txt" \
    && grep "  $tarball\$" SHASUMS256.txt | sha256sum -c - \
    && mkdir -p /out/opt/sbx-agents/node \
    && tar -xJf "$tarball" -C /out/opt/sbx-agents/node --strip-components=1 \
    && rm -rf /out/opt/sbx-agents/node/include /out/opt/sbx-agents/node/share \
    && cp -L "$(dpkg -L libatomic1 | grep '/libatomic\.so\.1$')" /out/opt/sbx-agents/node/lib/ \
    && LD_LIBRARY_PATH=/out/opt/sbx-agents/node/lib /out/opt/sbx-agents/node/bin/node --version | grep -Fx "v${NODE_VERSION}"
# npm's integrity field is "sha512-<base64 digest>"; compare it with the tarball's own digest.
RUN tgz="cc-safety-net-${CCSN_VERSION}.tgz" \
    && curl -fsSLO "https://registry.npmjs.org/cc-safety-net/-/$tgz" \
    && want="$(printf '%s' "${CCSN_INTEGRITY#sha512-}" | base64 -d | od -An -tx1 -v | tr -d ' \n')" \
    && echo "$want  $tgz" | sha512sum -c - \
    && mkdir -p /out/opt/sbx-agents/cc-safety-net \
    && tar -xzf "$tgz" -C /out/opt/sbx-agents/cc-safety-net --strip-components=1
COPY layer/ /out/opt/sbx-agents/layer/

FROM scratch
COPY --from=build /out/ /
