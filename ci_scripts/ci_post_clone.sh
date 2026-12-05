#!/bin/sh
# Xcode Cloud: writes the Hammerhead client secret from the secret environment variable HAMMERHEAD_CLIENT_SECRET
# into the ignored Config/Secrets.xcconfig. Without the variable, archives stop with an error in
# scripts/hammerhead-secret.sh so no TestFlight or App Store build ships without Hammerhead.
set -eu
if [ -n "${HAMMERHEAD_CLIENT_SECRET:-}" ]; then
    umask 077
    # xcconfig files treat // as a comment; $() expands to nothing and keeps the slashes intact.
    escaped=$(printf '%s' "$HAMMERHEAD_CLIENT_SECRET" | sed 's#//#/$()/#g')
    printf 'HAMMERHEAD_CLIENT_SECRET = %s\n' "$escaped" > "$CI_PRIMARY_REPOSITORY_PATH/Config/Secrets.xcconfig"
else
    echo "warning: HAMMERHEAD_CLIENT_SECRET is not set in this Xcode Cloud workflow; archives will fail." >&2
fi
