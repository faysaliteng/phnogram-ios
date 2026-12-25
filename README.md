# Phnogram for iOS

The iPhone app of the Phnogram messenger. It talks only to the Phnogram server.

This is a modified version of [Telegram for iOS](https://github.com/TelegramMessenger/Telegram-iOS), release 13.2, by the
Telegram developers. Phnogram is an independent project and is not affiliated with them. Main changes: name, icons and
colours, server address and keys, links; no wallet, no ads, no Premium sale, no card forms (Lunin and Verified are sold by Apple in-app purchase only). The commits after the import
of the upstream release show every change.

## Licence

Upstream publishes its iOS app under the GNU General Public License, version 2 or later. This version stays under it; the
text is in [LICENSE](LICENSE). Copyright of the original code stays with its authors, and parts under `third-party`,
`submodules` and the git submodules carry their own licences in their folders.
[THIRD_PARTY_NOTICES.txt](THIRD_PARTY_NOTICES.txt) holds all of them, and the app shows the same text in Settings, Open Source
Licenses. After a change of a library run `python3 phnogram/make_licences.py`.

## Build in GitHub Actions, no Apple account needed

1. Open **Actions**, choose **Simulator app**, press **Run workflow**.
2. Enter the IP address and port of a Phnogram server, or keep the defaults to see only the start screen.
3. When the run ends, download `Phnogram-screenshots` and `Phnogram-simulator` from its page.

If the run stops at its time limit, start it again: it continues from its saved cache.

## Build on a Mac

Needs Xcode 27.1 and Python 3.

```sh
git submodule update --init --recursive
python3 phnogram/configure.py 127.0.0.1 2443
python3 phnogram/patch_libraries.py
python3 build-system/Make/Make.py --overrideXcodeVersion --cacheDir "$HOME/phnogram-bazel-cache" build \
    --configurationPath phnogram/configuration.json --xcodeManagedCodesigning \
    --buildNumber 1 --configuration debug_sim_arm64
```

The app is in `bazel-bin/Telegram/Telegram.ipa`. On a Mac with little memory, first copy `phnogram/ci.bazelrc` to
`phnogram/local.bazelrc`. Many folders and code names keep their upstream spelling, so that later upstream releases can
be merged.
