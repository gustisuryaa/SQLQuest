#!/bin/sh
set -eu
cd "$(dirname "$0")"
tmp=$(mktemp -d)
trap 'rm -f "$tmp/check"; rmdir "$tmp"' EXIT
swiftc -swift-version 6 -parse-as-library verify.swift SQLQuest.swiftpm/DataModels.swift SQLQuest.swiftpm/QuestModel.swift SQLQuest.swiftpm/*ViewModel.swift -o "$tmp/check"
"$tmp/check"
