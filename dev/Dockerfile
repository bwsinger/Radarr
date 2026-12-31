# Keep runtime, UI, native dependencies and Core source on the same upstream release.
FROM node:24-bookworm@sha256:6449e19d8184d84062525b6a7524def03146c2cb04a7f08b076680d0e8e4240a AS ui-build
WORKDIR /src
COPY package.json yarn.lock ./
RUN yarn install --frozen-lockfile --ignore-scripts --non-interactive
COPY tsconfig.json ./
COPY frontend/ frontend/
RUN yarn webpack --config ./frontend/build/webpack.config.js --env production \
    && test -s _output/UI/index.html && test -s _output/UI/Content/styles.css

FROM lscr.io/linuxserver/radarr@sha256:c960f2b52ec6542dbe6707c5a21e696a7c74fd8b17997454f4d10a55dacee133
ARG DEV_REVISION
LABEL org.opencontainers.image.source="https://github.com/bwsinger/Radarr" \
      org.opencontainers.image.revision="${DEV_REVISION}" \
      media-server.custom-features="zero-filled-video-recovery,import-minimum-score"
# Preserve the media probe. Replace the UI and self-contained runtime.
RUN apk upgrade --no-cache \
    && apk add --no-cache 'sqlite-libs>=3.54.1-r2' 'libxslt>=1.1.43-r4' 'libxml2>=2.13.9-r3' \
    && find /app/radarr/bin -mindepth 1 -maxdepth 1 ! -name ffprobe ! -name LICENSE ! -name LICENSE.md -exec rm -rf {} +
COPY .dev-build/ /app/radarr/bin/
COPY --from=ui-build /src/_output/UI/ /app/radarr/bin/UI/
RUN chmod -R a+rX /app/radarr/bin
