# deps-android-valkey

Cross-builds **valkey-server** for Android `arm64-v8a` and publishes it as a GitHub Release asset.

## Release tag

`{VERSION}-{GITHUB_RUN_NUMBER}` — e.g. `8.0.2-12`

Asset: `libvalkey-server.so`

## Triggers

- Push to `main`
- Manual **workflow_dispatch**

## Local build

```bash
# Requires Android NDK (ANDROID_NDK_HOME or sdk.dir/ndk)
make android
# → dist/arm64-v8a/libvalkey-server.so
```

Pin upstream Valkey in [`VERSION`](VERSION).
