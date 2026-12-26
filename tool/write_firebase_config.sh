#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."

missing=()

resolve() {
  local name=$1 placeholder=$2 value=${!1:-}
  if [[ -z $value ]]; then
    missing+=("$name")
    value=$placeholder
  elif [[ ! $value =~ ^[A-Za-z0-9._:/@+-]+$ ]]; then
    echo "error: $name contains unexpected characters" >&2
    exit 1
  fi
  printf -v "$name" '%s' "$value"
}

resolve FIREBASE_PROJECT_ID pay2win-placeholder
resolve FIREBASE_MESSAGING_SENDER_ID 000000000000
resolve FIREBASE_AUTH_DOMAIN pay2win-placeholder.firebaseapp.com
resolve FIREBASE_STORAGE_BUCKET pay2win-placeholder.appspot.com
resolve FIREBASE_ANDROID_API_KEY A-placeholder-that-is-not-a-real-key-00
resolve FIREBASE_ANDROID_APP_ID 1:000000000000:android:0000000000000000
resolve FIREBASE_IOS_API_KEY A-placeholder-that-is-not-a-real-key-00
resolve FIREBASE_IOS_APP_ID 1:000000000000:ios:0000000000000000
resolve FIREBASE_WEB_API_KEY A-placeholder-that-is-not-a-real-key-00
resolve FIREBASE_WEB_APP_ID 1:000000000000:web:0000000000000000
resolve ANDROID_PACKAGE_NAME com.guydangerousstudios.pay2win
resolve IOS_BUNDLE_ID com.guydangerousstudios.pay2win

if [[ ! $FIREBASE_IOS_API_KEY =~ ^A[A-Za-z0-9_-]{38}$ ]]; then
  echo "error: FIREBASE_IOS_API_KEY is not an API key (39 characters, starts with A)" >&2
  exit 1
fi
if [[ ! $FIREBASE_IOS_APP_ID =~ ^1:[0-9]+:ios:[0-9a-f]+$ ]]; then
  echo "error: FIREBASE_IOS_APP_ID does not look like 1:<number>:ios:<hex>" >&2
  exit 1
fi

if ((${#missing[@]})); then
  if [[ ${REQUIRE_FIREBASE_CONFIG:-false} == true ]]; then
    echo "error: missing Firebase settings: ${missing[*]}" >&2
    exit 1
  fi
  echo "Using placeholders for: ${missing[*]}"
fi

write() {
  if [[ -e $1 ]]; then
    echo "Keeping existing $1"
    cat > /dev/null
  else
    cat > "$1"
    echo "Wrote $1"
  fi
}

write .env <<EOF
FIREBASE_PROJECT_ID=$FIREBASE_PROJECT_ID
FIREBASE_AUTH_DOMAIN=$FIREBASE_AUTH_DOMAIN
FIREBASE_STORAGE_BUCKET=$FIREBASE_STORAGE_BUCKET
FIREBASE_MESSAGING_SENDER_ID=$FIREBASE_MESSAGING_SENDER_ID
APP_NAME=Pay2Win
EOF

write lib/firebase_options.dart <<EOF
import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) return web;
    return switch (defaultTargetPlatform) {
      TargetPlatform.android => android,
      TargetPlatform.iOS => ios,
      final platform => throw UnsupportedError(
          'DefaultFirebaseOptions have not been configured for \${platform.name}.',
        ),
    };
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: '$FIREBASE_WEB_API_KEY',
    appId: '$FIREBASE_WEB_APP_ID',
    messagingSenderId: '$FIREBASE_MESSAGING_SENDER_ID',
    projectId: '$FIREBASE_PROJECT_ID',
    authDomain: '$FIREBASE_AUTH_DOMAIN',
    storageBucket: '$FIREBASE_STORAGE_BUCKET',
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: '$FIREBASE_ANDROID_API_KEY',
    appId: '$FIREBASE_ANDROID_APP_ID',
    messagingSenderId: '$FIREBASE_MESSAGING_SENDER_ID',
    projectId: '$FIREBASE_PROJECT_ID',
    storageBucket: '$FIREBASE_STORAGE_BUCKET',
  );

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: '$FIREBASE_IOS_API_KEY',
    appId: '$FIREBASE_IOS_APP_ID',
    messagingSenderId: '$FIREBASE_MESSAGING_SENDER_ID',
    projectId: '$FIREBASE_PROJECT_ID',
    storageBucket: '$FIREBASE_STORAGE_BUCKET',
    iosBundleId: '$IOS_BUNDLE_ID',
  );
}
EOF

write android/app/google-services.json <<EOF
{
  "project_info": {
    "project_number": "$FIREBASE_MESSAGING_SENDER_ID",
    "project_id": "$FIREBASE_PROJECT_ID",
    "storage_bucket": "$FIREBASE_STORAGE_BUCKET"
  },
  "client": [
    {
      "client_info": {
        "mobilesdk_app_id": "$FIREBASE_ANDROID_APP_ID",
        "android_client_info": {
          "package_name": "$ANDROID_PACKAGE_NAME"
        }
      },
      "api_key": [{ "current_key": "$FIREBASE_ANDROID_API_KEY" }],
      "services": {
        "appinvite_service": { "other_platform_oauth_client": [] }
      }
    }
  ],
  "configuration_version": "1"
}
EOF
