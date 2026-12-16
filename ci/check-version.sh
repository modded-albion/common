#!/usr/bin/env bash
# Stop a release when the tag does not agree with the version of the project.
# Usage: ci/check-version.sh BUILD_DIR TAG
# The tag must be v<VERSION>. VERSION comes from project() in CMakeLists.txt, and vcpkg.json must have the same version.
set -euo pipefail

build=${1:?Usage: check-version.sh BUILD_DIR TAG}
tag=${2:?}

version=$(sed -n 's/^CMAKE_PROJECT_VERSION:STATIC=//p' "$build/CMakeCache.txt")
manifest=$(python3 -I -c 'import json, sys; print(json.load(open(sys.argv[1]))["version-string"])' vcpkg.json)

[[ -n $version ]] || {
  echo "::error::$build/CMakeCache.txt has no CMAKE_PROJECT_VERSION" >&2
  exit 1
}
[[ $tag == "v$version" ]] || {
  echo "::error::The tag $tag does not agree with the project version $version" >&2
  exit 1
}
[[ $manifest == "$version" ]] || {
  echo "::error::vcpkg.json has the version $manifest, but the project version is $version" >&2
  exit 1
}
echo "Version $version"
