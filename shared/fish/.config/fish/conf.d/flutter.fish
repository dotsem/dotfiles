# Android SDK
set -gx ANDROID_HOME $HOME/Android/Sdk
set -gx ANDROID_SDK_ROOT $ANDROID_HOME
fish_add_path --global --path $ANDROID_HOME/cmdline-tools/latest/bin
fish_add_path --global --path $ANDROID_HOME/platform-tools
fish_add_path --global --path $ANDROID_HOME/emulator

# Flutter
fish_add_path --global --path $HOME/.local/share/flutter/bin
