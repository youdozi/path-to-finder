#!/bin/sh
set -eu

cd "$(dirname "$0")/.."
developer_dir=$(xcode-select -p)
developer_library="$developer_dir/Library/Developer"

if [ -d "$developer_library/Frameworks/Testing.framework" ]; then
    # SwiftPM on some Command Line Tools releases omits these paths.
    set -- -Xswiftc -F -Xswiftc "$developer_library/Frameworks" \
        -Xlinker -rpath -Xlinker "$developer_library/Frameworks" \
        -Xlinker -rpath -Xlinker "$developer_library/usr/lib" "$@"
fi

exec swift test --disable-xctest "$@"
