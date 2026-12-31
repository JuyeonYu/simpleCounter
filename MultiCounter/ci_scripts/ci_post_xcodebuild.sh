#!/bin/sh
# Xcode Cloud가 xcodebuild를 돌릴 때마다 부른다. "Store Screenshots"의 테스트가 성공했을 때만 일하고, 나머지(PR Check, 배포)는 바로 끝난다.
[ "$CI_WORKFLOW" = "Store Screenshots" ] || exit 0
[ "$CI_XCODEBUILD_ACTION" = "test-without-building" ] || exit 0
[ "$CI_XCODEBUILD_EXIT_CODE" = "0" ] || exit 0
[ -z "$CI_PULL_REQUEST_NUMBER" ] || exit 0

cd "$(dirname "$0")" || exit 1
exec xcrun python3 cloud_probe.py "$CI_RESULT_BUNDLE_PATH" 37
