#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
dotnet_bin="${DOTNET_BIN:-$HOME/.local/share/arr-dev-dotnet/dotnet}"
export DOTNET_CLI_TELEMETRY_OPTOUT=1 DOTNET_PROCESSOR_COUNT=2
rm -rf .dev-build
publish_args=(
  -c Release -f net10.0 -r linux-musl-x64 --self-contained true
  -p:NuGetLockFilePath=packages.dev.lock.json -p:RestoreLockedMode=true
  -p:UseSharedCompilation=false -p:SolutionDir="$PWD/src/"
  -p:RuntimeIdentifiers=linux-musl-x64 -p:AssemblyVersion=6.4.4.10685
  -p:AssemblyConfiguration=media-server-dev --nologo
)
"$dotnet_bin" publish src/NzbDrone.Console/Radarr.Console.csproj "${publish_args[@]}" -o .dev-build
"$dotnet_bin" publish src/NzbDrone.Update/Radarr.Update.csproj "${publish_args[@]}" -o .dev-build/Radarr.Update
# A fresh context avoids reusing stale publish files with identical size and mtime.
image_id=$(mktemp)
trap 'rm -f "$image_id"' EXIT
tar --exclude=node_modules -cf - dev/Dockerfile .dev-build package.json yarn.lock tsconfig.json frontend | docker build -f dev/Dockerfile \
  --build-arg DEV_REVISION="$(git rev-parse HEAD)" --iidfile "$image_id" -
image=$(cat "$image_id")
# Verify every published file before promoting the local image tag.
(cd .dev-build && find . -type f -exec sha256sum {} +) |
  docker run --rm -i --network none --read-only --cap-drop ALL \
    --workdir /app/radarr/bin --entrypoint /usr/bin/sha256sum "$image" -c -
docker tag "$image" radarr-dev:local
