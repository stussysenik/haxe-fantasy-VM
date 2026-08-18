# Haxe Fantasy VM — Changelog

All notable changes to this project are documented here. This project adheres to [Semantic Versioning](https://semver.org/).

## [0.1.0] - Initial scaffold

### Features
- IR types, token seam, value types (32-bit + 64-bit)
- Compiler pipeline: tokenizer, parser, emitter, chunk
- VM runtime: 32-bit legacy + 64-bit primary target
- Layout engine: flex-inspired integer-only
- Canvas 2D render target (32-bit + 64-bit)
- Ecosystem: storefront, creator profiles, revenue engine
- PHP backend with SQLite persistence
- Console UI (browser)

### Build
- Haxe build pipeline (`build.hxml`, `build64.hxml`)
- Semantic release with conventional commits
- Git hooks (commitlint via Husky)
- GitHub Actions CI
