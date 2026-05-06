#!/usr/bin/env bash
set -euo pipefail

PROJECT="LUMEN.xcodeproj"
SCHEME="LUMEN"
DERIVED_DATA_PATH="${DERIVED_DATA_PATH:-.build/DerivedData}"
TEST_ONLY="${TEST_ONLY:-LUMENTests}"

if [[ -z "${DESTINATION:-}" ]]; then
  SIMULATOR_ID="$(
    xcodebuild -project "$PROJECT" -scheme "$SCHEME" -showdestinations 2>/dev/null |
      awk '/platform:iOS Simulator/ && /arch:arm64/ && /name:iPhone/ && /OS:26\.4/ {
        if (match($0, /id:[^,}]*/)) {
          print substr($0, RSTART + 3, RLENGTH - 3)
          exit
        }
      }'
  )"
  if [[ -z "$SIMULATOR_ID" ]]; then
    SIMULATOR_ID="$(
      xcodebuild -project "$PROJECT" -scheme "$SCHEME" -showdestinations 2>/dev/null |
        awk '/platform:iOS Simulator/ && /arch:arm64/ && /name:iPhone/ {
          if (match($0, /id:[^,}]*/)) {
            print substr($0, RSTART + 3, RLENGTH - 3)
            exit
          }
        }'
    )"
  fi
  DESTINATION="platform=iOS Simulator,id=${SIMULATOR_ID},arch=arm64"
fi

xcodebuild \
  -project "$PROJECT" \
  -scheme "$SCHEME" \
  -destination "$DESTINATION" \
  -derivedDataPath "$DERIVED_DATA_PATH" \
  -parallel-testing-enabled NO \
  -only-testing:"$TEST_ONLY" \
  -skip-testing:LUMENUITests \
  test
