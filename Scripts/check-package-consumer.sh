#!/bin/bash

# Exercise the repository as a Git URL dependency, never as a local path package.
set -euo pipefail

readonly script_directory="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
readonly repository_root="$(cd "${script_directory}/.." && pwd)"
readonly revision="$(git -C "${repository_root}" rev-parse "${1:-HEAD}^{commit}")"
temporary_directory="$(mktemp -d "${TMPDIR:-/tmp}/forgerulecore-consumer.XXXXXX")"
readonly temporary_directory
trap 'rm -rf "${temporary_directory}"' EXIT

# Only committed files reach the consumer, with the normal ForgeRuleCore identity.
git clone --bare --quiet --no-local "${repository_root}" "${temporary_directory}/ForgeRuleCore.git"

python3 - "${temporary_directory}" "${revision}" <<'PY'
import json
from pathlib import Path
import sys

temporary_directory = Path(sys.argv[1])
revision = sys.argv[2]
consumer = temporary_directory / "Consumer"
sources = consumer / "Sources" / "Consumer"
sources.mkdir(parents=True)
repository_url = json.dumps((temporary_directory / "ForgeRuleCore.git").as_uri())
(consumer / "Package.swift").write_text(f'''// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "Consumer",
    platforms: [.macOS(.v13)],
    dependencies: [.package(url: {repository_url}, revision: "{revision}")],
    targets: [
        .executableTarget(
            name: "Consumer",
            dependencies: [.product(name: "ForgeRuleCore", package: "ForgeRuleCore")]
        ),
    ]
)
''')
(sources / "main.swift").write_text('''import ForgeRuleCore

precondition(DomainExactSet(["example.com"]).contains("Example.COM"))
print("ForgeRuleCore Git URL consumer passed")
''')
PY

swift run \
    --package-path "${temporary_directory}/Consumer" \
    --cache-path "${temporary_directory}/cache" \
    --config-path "${temporary_directory}/config" \
    --scratch-path "${temporary_directory}/build" \
    Consumer
