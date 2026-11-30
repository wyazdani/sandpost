#!/bin/sh
# Run any `flutter ...` command in a container so no local SDK is needed.
#   ./flutter-docker.sh pub get
#   ./flutter-docker.sh analyze
#   ./flutter-docker.sh build web --release
# The image tag is the single source of truth for the Flutter version
# (keep it in sync with .fvmrc).
FLUTTER_IMAGE="${FLUTTER_IMAGE:-ghcr.io/cirruslabs/flutter:3.44.0}"

# Git Bash on Windows rewrites /paths in arguments; turn that off and use a
# Windows-style path for the bind mount.
export MSYS_NO_PATHCONV=1
HERE="$(cd "$(dirname "$0")" && (pwd -W 2>/dev/null || pwd))"

exec docker run --rm \
  -v "$HERE:/app" \
  -v sandpost-flutter-pub-cache:/root/.pub-cache \
  -w /app \
  "$FLUTTER_IMAGE" \
  flutter "$@"
