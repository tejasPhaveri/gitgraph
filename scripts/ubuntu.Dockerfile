FROM ubuntu:24.04 AS build
ENV DEBIAN_FRONTEND=noninteractive
RUN apt-get update && apt-get install -y --no-install-recommends \
    ca-certificates clang-19 lld-19 git curl patchelf unzip xz-utils desktop-file-utils \
    libwayland-dev libxkbcommon-dev libxcb1-dev libxcb-randr0-dev \
    libfreetype-dev libharfbuzz-dev libfontconfig-dev fonts-dejavu-core \
    && rm -rf /var/lib/apt/lists/*
WORKDIR /src
COPY scripts/ubuntu-wgpu.sh scripts/blood scripts/linux-cc.sh scripts/
RUN ./scripts/ubuntu-wgpu.sh
COPY app/package.blood app/package.lock app/
RUN ./scripts/blood pkg fetch
COPY app/ app/
COPY tui/ tui/
COPY scripts/build-ubuntu.sh scripts/build-tui.sh scripts/tui.sh scripts/version.sh scripts/
COPY assets/ assets/
RUN ./scripts/build-ubuntu.sh
RUN ./scripts/build-tui.sh

FROM ubuntu:24.04 AS verify
ENV DEBIAN_FRONTEND=noninteractive
COPY --from=build /src/dist/*.deb /out/
RUN apt-get update && apt-get install -y --no-install-recommends \
    /out/*.deb xvfb xauth weston && rm -rf /var/lib/apt/lists/*
COPY scripts/verify-ubuntu.sh scripts/sample.sh /src/scripts/
USER ubuntu
ARG LIMIT=90
RUN LIMIT="$LIMIT" /src/scripts/verify-ubuntu.sh

# A server has no display and none of the desktop libraries, so neither does this image.
FROM ubuntu:24.04 AS verify-tui
RUN apt-get update && apt-get install -y --no-install-recommends git && rm -rf /var/lib/apt/lists/*
COPY --from=build /src/dist/dal-gitgraph-tui-* /out/
COPY scripts/verify-tui.sh scripts/sample.sh /src/scripts/
USER ubuntu
RUN /src/scripts/verify-tui.sh /out/dal-gitgraph-tui-*

FROM scratch AS package
COPY --from=verify /out/ /
COPY --from=verify-tui /out/ /
