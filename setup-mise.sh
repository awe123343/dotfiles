#!/bin/sh
set -eu

# Run once per machine after installing mise. Zim loads completions on startup.
mise use -g node@lts ruby@latest java@zulu-25 aws-cli@latest gcloud@latest
mise settings add idiomatic_version_file_enable_tools node

# Optional SDKs
# mise use -g flutter@3.24.5
# mise install java@zulu-8 java@zulu-11 java@zulu-17 java@zulu-21
