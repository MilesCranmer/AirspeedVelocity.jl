# Changelog

## [0.6.7](https://github.com/MilesCranmer/AirspeedVelocity.jl/compare/v0.6.6...v0.6.7) (2027-01-02)


### Features

* allow disabling depot caching ([#175](https://github.com/MilesCranmer/AirspeedVelocity.jl/issues/175)) ([4b337e8](https://github.com/MilesCranmer/AirspeedVelocity.jl/commit/4b337e817bd175a1b2153b991989bfa305b49437))


### Bug Fixes

* install extra packages before the benchmarked package ([#152](https://github.com/MilesCranmer/AirspeedVelocity.jl/issues/152)) ([1b34df3](https://github.com/MilesCranmer/AirspeedVelocity.jl/commit/1b34df3f83d3656e289ea2c1614e4282bf371fc2))
* move away from pull_request_target ([#170](https://github.com/MilesCranmer/AirspeedVelocity.jl/issues/170)) ([29f5dd0](https://github.com/MilesCranmer/AirspeedVelocity.jl/commit/29f5dd022c97b51358715c34516e13fff97d2c16)), closes [#169](https://github.com/MilesCranmer/AirspeedVelocity.jl/issues/169)

## [0.6.6](https://github.com/MilesCranmer/AirspeedVelocity.jl/compare/v0.6.5...v0.6.6) (2026-10-15)


### Bug Fixes

* disable per-add auto-precompile when building benchmark env ([#162](https://github.com/MilesCranmer/AirspeedVelocity.jl/issues/162)) ([76d32c1](https://github.com/MilesCranmer/AirspeedVelocity.jl/commit/76d32c122ca015517100754ea5260444281b696e)), closes [#160](https://github.com/MilesCranmer/AirspeedVelocity.jl/issues/160)

## [0.6.5](https://github.com/MilesCranmer/AirspeedVelocity.jl/compare/v0.6.4...v0.6.5) (2026-01-24)

### Features

* develop packages in `[sources]` before adding parent ([#126](https://github.com/MilesCranmer/AirspeedVelocity.jl/issues/126)) ([a4f1051](https://github.com/MilesCranmer/AirspeedVelocity.jl/commit/a4f10516340297d30380fc43e4bdc5c6fb91b1df))
* use Julia version in plot artifact name to avoid name collisions ([#120](https://github.com/MilesCranmer/AirspeedVelocity.jl/issues/120)) ([315c11b](https://github.com/MilesCranmer/AirspeedVelocity.jl/commit/315c11b51ceee8ebd6063d70cff6ae499a040d28))


### Bug Fixes

* **docs:** ToC and video links ([#129](https://github.com/MilesCranmer/AirspeedVelocity.jl/issues/129)) ([272809a](https://github.com/MilesCranmer/AirspeedVelocity.jl/commit/272809a43b566af04abbac367e82148081db35e3))


## [0.6.4](https://github.com/MilesCranmer/AirspeedVelocity.jl/compare/v0.6.3...v0.6.4) (2025-12-22)

### Features

* add support for fixed time units ([#123](https://github.com/MilesCranmer/AirspeedVelocity.jl/issues/123)) ([baacb50](https://github.com/MilesCranmer/AirspeedVelocity.jl/commit/baacb506854b2ca4393d9e9c3630f08875d12a21))


## [0.0.1](https://github.com/MilesCranmer/AirspeedVelocity.jl/releases/tag/v0.0.1) (2025-12-22)


## [0.6.3](https://github.com/MilesCranmer/AirspeedVelocity.jl/compare/v0.6.2...v0.6.3) (2025-10-20)

### Features

* configurable marketplace action ([2a75dc4](https://github.com/MilesCranmer/AirspeedVelocity.jl/commit/2a75dc496a1e38f61586bf2c7ac1d85e1b0811b0))
* enable job summaries in github action ([bad3250](https://github.com/MilesCranmer/AirspeedVelocity.jl/commit/bad3250fed6ce6529696c6cfa881fd9b7b2fcd4e))
* enable job summaries in github action ([36b3c48](https://github.com/MilesCranmer/AirspeedVelocity.jl/commit/36b3c48036749b9b5049e86cb880610417b6c85b))
* mask GITHUB_TOKEN where not needed ([fd78ed4](https://github.com/MilesCranmer/AirspeedVelocity.jl/commit/fd78ed43ceeb5ef5e942c8f0c91b3d08c0243890))


### Bug Fixes

* parsing of URLs on 1.12 ([9ea1bf1](https://github.com/MilesCranmer/AirspeedVelocity.jl/commit/9ea1bf101268aa423fa8d89d079a69732be0a2c4))
* URL parsing on 1.12 ([51bd141](https://github.com/MilesCranmer/AirspeedVelocity.jl/commit/51bd141d31a08d112f63139bda0d948a2ce4be38))


## [0.6.2](https://github.com/MilesCranmer/AirspeedVelocity.jl/compare/v0.6.1...v0.6.2) (2025-05-15)

### Features

* show uncertainties in ratio ([9fccf0b](https://github.com/MilesCranmer/AirspeedVelocity.jl/commit/9fccf0b2e1a61ab219a9c7d8cfa801f49d377eda))
* show uncertainties in ratio ([3e869e9](https://github.com/MilesCranmer/AirspeedVelocity.jl/commit/3e869e90b631f90c8f0e1af3f2957f0660c2e474))


## [0.6.1](https://github.com/MilesCranmer/AirspeedVelocity.jl/compare/v0.6.0...v0.6.1) (2025-01-29)

### Features

* don't say "Found benchmark script" if it wasn't found ([#68](https://github.com/MilesCranmer/AirspeedVelocity.jl/issues/68)) ([ff7626f](https://github.com/MilesCranmer/AirspeedVelocity.jl/commit/ff7626ffb96e98d88bc863d31a8aab02cf88a2d8))
* support all the forms that `]add blah` supports ([#62](https://github.com/MilesCranmer/AirspeedVelocity.jl/issues/62)) ([a684f8d](https://github.com/MilesCranmer/AirspeedVelocity.jl/commit/a684f8d82504c5631631b1430702350262a2d7fc))


## [0.6.0](https://github.com/MilesCranmer/AirspeedVelocity.jl/compare/v0.5.3...v0.6.0) (2024-06-18)


## [0.5.3](https://github.com/MilesCranmer/AirspeedVelocity.jl/compare/v0.5.2...v0.5.3) (2024-06-10)

### Features

* add `--filter` flag to filter tests ([06d38cc](https://github.com/MilesCranmer/AirspeedVelocity.jl/commit/06d38cc36c29b13f76e27acf89eae57cd0741a99))


## [0.5.2](https://github.com/MilesCranmer/AirspeedVelocity.jl/compare/v0.5.1...v0.5.2) (2024-04-11)

### Bug Fixes

* compatibility with 1.11 ([fb82009](https://github.com/MilesCranmer/AirspeedVelocity.jl/commit/fb82009fabb296394f5a0fb4ef08683cf7664b47))


## [0.5.1](https://github.com/MilesCranmer/AirspeedVelocity.jl/compare/v0.5.0...v0.5.1) (2024-04-06)


## [0.5.0](https://github.com/MilesCranmer/AirspeedVelocity.jl/compare/v0.4.4...v0.5.0) (2024-02-26)


## [0.4.4](https://github.com/MilesCranmer/AirspeedVelocity.jl/compare/v0.4.3...v0.4.4) (2023-12-18)


## [0.4.3](https://github.com/MilesCranmer/AirspeedVelocity.jl/compare/v0.4.2...v0.4.3) (2023-08-11)


## [0.4.2](https://github.com/MilesCranmer/AirspeedVelocity.jl/compare/v0.4.1...v0.4.2) (2023-05-09)


## [0.4.1](https://github.com/MilesCranmer/AirspeedVelocity.jl/compare/v0.4.0...v0.4.1) (2023-04-24)


## [0.4.0](https://github.com/MilesCranmer/AirspeedVelocity.jl/compare/v0.3.1...v0.4.0) (2023-04-24)


## [0.3.1](https://github.com/MilesCranmer/AirspeedVelocity.jl/compare/v0.3.0...v0.3.1) (2023-04-18)


## [0.3.0](https://github.com/MilesCranmer/AirspeedVelocity.jl/compare/v0.2.0...v0.3.0) (2023-04-10)


## [0.2.0](https://github.com/MilesCranmer/AirspeedVelocity.jl/compare/v0.1.0...v0.2.0) (2023-04-09)


## [0.1.0](https://github.com/MilesCranmer/AirspeedVelocity.jl/compare/v0.0.1...v0.1.0) (2023-04-09)
