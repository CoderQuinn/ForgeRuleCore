# ForgeRuleCore

<p align="center">
  <strong>English</strong> |
  <a href="README.zh-CN.md">简体中文</a>
</p>

[![CI](https://github.com/CoderQuinn/ForgeRuleCore/actions/workflows/ci.yml/badge.svg?branch=feat-0.1.0)](https://github.com/CoderQuinn/ForgeRuleCore/actions/workflows/ci.yml)
![Swift Testing](https://img.shields.io/badge/tests-Swift_Testing-orange?logo=swift)
![Status](https://img.shields.io/badge/status-mvp_kernel-blue)
![Platform](https://img.shields.io/badge/platform-iOS%2015%2B%20%7C%20macOS%2013%2B-blue)
![SPM](https://img.shields.io/badge/SPM-compatible-brightgreen)
![License](https://img.shields.io/github/license/CoderQuinn/ForgeRuleCore)

Swift package: shared **rule kernel** for routing and DNS (`RuleCore`, `GeoSiteDB`, `GeoIPDB`, flow adapter `FlowRuleClassifier`).

- **Product:** `ForgeRuleCore`
- **Import:** `import ForgeRuleCore`
- **Assembly:** `ForgeRuleCoreBundle.makeRuleCore` / `makeFlowClassifier`
- **Package entry:** repository root for SwiftPM Git URL and local dependencies. The existing `ForgeRuleCore/` package entry remains supported; both share one manifest, source tree, tests, and resources.

## Xray-style config (narrow subset)

- **Routing:** decode `RoutingConfigJSON`, then call `FieldRoutingRuleFactory.compile(fields:)`. The result contains ordered accepted rules plus a diagnostic with the original row index and stable reason for every rejection; require `isSuccessful` before installing the rules. `makeRule(from:)` and `makeRules(from:)` remain compatibility projections that omit diagnostics. The narrow compiler accepts one primitive per `field` row: a single `domain` entry (`geosite:` / `full:` / `domain:` / `keyword:` / plain suffix) or a single `ip` entry (`geoip:` / `geoip:!cn`). Multiple domain entries, domain+ip composition, any non-empty `network`, `regexp:`, and `IP-CIDR` are not supported yet.
- **DNS:** decode `DNSRoutingConfigJSON` for `hosts` and mixed `servers` (string or object). DoH, `expectIPs` validation, and `skipFallback` orchestration belong in your DNS service, not in this package.
- **GeoMMDB:** every `MMDBReader` owns an independent immutable database handle. Create a replacement rule snapshot to reload; there is no in-place `reopen`. Official pinned MaxMind test fixtures cover IPv4 byte order, independent databases, open failure isolation, and teardown.
- **Bundle assembly:** the App Group container must contain `Rules/geosite.json` and `Rules/geoip.mmdb` as files, matching the QuantumLink path contract. `ForgeRuleCoreBundleError` distinguishes an unresolved container, a missing resource, malformed geosite data, and MMDB open failure. Resource versioning and persistence remain host responsibilities.
- **Classification identity:** pass the immutable manifest or bundle identity as `RuleRevision` when assembling `RuleCore`. `RuleClassification` returns that snapshot revision together with the normalized evaluated input; DNS-originated domain facts retain their source revision across `FlowFactsResolver`, while FakeIP fallback clears stale DNS provenance.
- **Atomic lifecycle:** wrap a revisioned `RuleCore` in `RuleCoreSnapshot`, then use `RuleCoreProvider` to validate and atomically activate replacements without holding the classification read lock. One previously accepted snapshot is retained as the last-known-good rollback candidate; rejected reloads and rollbacks leave state unchanged.

## Docs

- [ARCHITECTURE.md](ForgeRuleCore/docs/ARCHITECTURE.md) — stable contracts
- [TESTING.md](ForgeRuleCore/docs/TESTING.md) — unit-test governance (CI policy)
- [CONTRACT-TESTS.md](ForgeRuleCore/docs/CONTRACT-TESTS.md) — contract / regression test plan
- [技术文案.md](ForgeRuleCore/docs/技术文案.md) — code review notes

## Test locally

Tests require a Swift 6 toolchain with the bundled `Testing` module; CI uses
Xcode 16.4. The Swift 5.9 manifest version is not a promise of test-suite support
on Swift 5.9. No additional `swift-testing` package is needed on the supported
test toolchain.

Public domain matcher and GeoSite query APIs normalize case, surrounding dots,
and whitespace just like their stored values. Internal evaluation reuses its
normalized domain to avoid repeating that work for each GeoSite index. Supported
field-rule prefixes are case-insensitive; unsupported `regexp:` remains rejected.

```bash
./Scripts/ci.sh
./Scripts/check-test-governance.sh
./Scripts/run-tests.sh
./Scripts/check-package-consumer.sh
./Scripts/coverage.sh
```

`./Scripts/ci.sh` is the canonical local and GitHub Actions gate. It runs the
86-test governance floor, clean Debug and Release builds/tests, strict Swift
concurrency diagnostics as errors, a generic iOS 15 arm64 build, and
first-party production coverage. It also runs the same tests and fixtures from
the repository-root package entry, then builds and runs a fresh Git URL consumer
at the checked-out commit. `check-package-consumer.sh` uses committed files only;
commit package changes before running it locally. The coverage gate is 95.00% (current baseline:
854/886 lines, 96.39%); vendored `libmaxminddb` and tests are excluded, while
the package's own Swift sources and `GeoMMDBBridge.c` remain in scope. The
resolved ForgeBase baseline is 0.3.0, which supplies the reviewed Swift 6
`Sendable` packet contracts.

## TODO

- DOMAIN / DOMAIN-SUFFIX / DOMAIN-KEYWORD (done as primitives; expand composite)
- DOMAIN-SET
- IP-CIDR
- GEOIP / GEOSITE (subset done)
- FINAL (via `.any`; see architecture)
