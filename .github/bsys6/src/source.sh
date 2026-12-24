#!/usr/bin/env bash
# SPDX-License-Identifier: MPL-2.0
# Source preparation for Noraneko build
set -eu

source $BSYS6/exports/target.sh
source $BSYS6/exports/version.sh

if [ -z "${SOURCE:-}" ]; then
  if [ ! -d "$SOURCEDIR" ]; then
    echo "Error: Source directory not found at $SOURCEDIR" >&2
    exit 1
  fi

  # Look for existing mozconfig in the repository
  # Priority: .github/workflows/mozconfigs/{platform}-{arch}.mozconfig
  platform_mozconfig="$SOURCEDIR/.github/workflows/mozconfigs/$TARGET-$ARCH.mozconfig"
  
  # Create mozconfig backup if needed
  # 箱のワークスペースは残るので、古い backup を使い続けないよう、repo に platform
  # mozconfig があれば毎回読み直す(版を上げた設定が効くように)。
  if [ -f "$platform_mozconfig" ]; then
    echo "-> Using platform mozconfig from $platform_mozconfig" >&2
    cp "$platform_mozconfig" "$SOURCEDIR/mozconfig.backup.$TARGET-$ARCH"
  elif [ ! -f "$SOURCEDIR/mozconfig.backup.$TARGET-$ARCH" ]; then
    if [ -f "$SOURCEDIR/mozconfig" ]; then
      echo "-> Creating mozconfig backup" >&2
      cp "$SOURCEDIR/mozconfig" "$SOURCEDIR/mozconfig.backup.$TARGET-$ARCH"
    else
      touch "$SOURCEDIR/mozconfig.backup.$TARGET-$ARCH"
    fi
  fi

  # Build mozconfig - start with the base
  mozconfig="$(cat "$SOURCEDIR/mozconfig.backup.$TARGET-$ARCH")"

  # Add platform-specific config from bsys6 assets (additional options)
  if [ -f "$BSYS6/../assets/$TARGET.mozconfig" ]; then
    mozconfig="$(cat <<EOF
$mozconfig
$(cat "$BSYS6/../assets/$TARGET.mozconfig")
EOF
    )"
  fi

  # Add branding (if not already in the base config)
  if ! echo "$mozconfig" | grep -q "with-branding"; then
    mozconfig="$(cat <<EOF
$mozconfig
ac_add_options --with-branding=$BRANDING_DIR
EOF
    )"
  fi

  # Add debug options if DEBUG is set
  if [ "${DEBUG:-}" == "true" ]; then
    if ! echo "$mozconfig" | grep -q "enable-debug"; then
      mozconfig="$(cat <<EOF
$mozconfig
ac_add_options --enable-debug
EOF
      )"
    fi
  fi

  # Add skip tests option if requested
  if [ "${SKIP_TESTS:-}" == "true" ] && [ "${PGO:-}" != "true" ]; then
    if ! echo "$mozconfig" | grep -q "disable-tests"; then
      mozconfig="$(cat <<EOF
$mozconfig
ac_add_options --disable-tests
EOF
      )"
    fi
  fi

  # Add PGO options
  if [ "${PGO:-}" == "true" ]; then
    if [ "${PGO_MODE:-use}" == "generate" ]; then
      export MOZ_PGO=1
      mozconfig="$(cat <<EOF
$mozconfig
ac_add_options --enable-profile-generate=cross
EOF
      )"
    else
      # PGO_PROFILE_PATH が無ければ、build.sh が Mozilla の profile をここに置く。
      pgo_profile="${PGO_PROFILE_PATH:-$WORKDIR/pgo/$TARGET-$ARCH.profdata}"

      if [ -n "${PGO_PROFILE_URL:-}" ]; then
        echo "-> Downloading PGO profile from $PGO_PROFILE_URL" >&2
        mkdir -p "$(dirname "$pgo_profile")"
        curl -fL "$PGO_PROFILE_URL" -o "$pgo_profile"
      fi

      # =cross は Rust にも渡す。aarch64 では、Mozilla の profile と Rust の関数名が合わない
      # (linux は x86_64 で取った profile。macos は 12,746 個のうち 419 個だけ同じ)ので、渡さない。
      pgo_use="--enable-profile-use=cross"
      if [ "$ARCH" == "aarch64" ] && [ -z "${PGO_PROFILE_PATH:-}${PGO_PROFILE_URL:-}" ]; then
        pgo_use="--enable-profile-use"
      fi

      mozconfig="$(cat <<EOF
$mozconfig
ac_add_options $pgo_use
ac_add_options --with-pgo-profile-path=$pgo_profile
EOF
      )"

      if [ -n "${PGO_JARLOG_PATH:-}" ]; then
        mozconfig="$(cat <<EOF
$mozconfig
ac_add_options --with-pgo-jarlog=$PGO_JARLOG_PATH
EOF
        )"
      fi
    fi
  fi

  # Add sccache configuration if enabled
  BSYS6_STATE_DIR="${BSYS6_STATE_DIR:-/tmp/bsys6-state}"
  USE_SCCACHE_FILE="$BSYS6_STATE_DIR/USE_SCCACHE"
  
  if [ -f "$USE_SCCACHE_FILE" ]; then
    USE_SCCACHE=$(cat "$USE_SCCACHE_FILE")
  else
    USE_SCCACHE="${USE_SCCACHE:-false}"
  fi
  
  if [ "$USE_SCCACHE" = "true" ]; then
    echo "-> Configuring sccache in mozconfig" >&2
    
    # Configure sccache with R2 bucket
    # Credentials already validated in setup_sccache.sh
    mozconfig="$(cat <<EOF
$mozconfig

# sccache configuration
ac_add_options --with-ccache=sccache
mk_add_options "export SCCACHE_BUCKET=$SCCACHE_BUCKET"
mk_add_options "export SCCACHE_ENDPOINT=$SCCACHE_ENDPOINT"
EOF
    )"
    
    # Add region if specified
    if [ -n "${SCCACHE_REGION:-}" ]; then
      mozconfig="$(cat <<EOF
$mozconfig
mk_add_options "export SCCACHE_REGION=$SCCACHE_REGION"
EOF
      )"
    fi
    
    # Configure verbose stats and max frame length
    mozconfig="$(cat <<EOF
$mozconfig
export CCACHE="sccache"
export SCCACHE_VERBOSE_STATS=1
# Workaround for https://github.com/mozilla/sccache/issues/459#issuecomment-618756635
mk_add_options "export SCCACHE_MAX_FRAME_LENGTH=50000000"
EOF
    )"
    

  else
    echo "-> sccache is disabled (credentials not available or not configured)" >&2
  fi

  # Check if mozconfig changed
  mozconfig_new_hash=$(echo "$mozconfig" | sha256sum | cut -d' ' -f1)
  mozconfig_old_hash=$(cat "$SOURCEDIR/mozconfig.hash" 2>/dev/null || echo "")

  if [ "$mozconfig_new_hash" != "$mozconfig_old_hash" ]; then
    echo "-> Updating mozconfig, target is $MOZ_TARGET" >&2
    echo "$mozconfig" > "$SOURCEDIR/mozconfig"
    echo "$mozconfig_new_hash" > "$SOURCEDIR/mozconfig.hash"
    export MOZCONFIG_CHANGED="true"
  fi

  export SOURCE="$SOURCEDIR"
fi
