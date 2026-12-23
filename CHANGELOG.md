## [3.0.0] - 2026-12-23
- **BREAKING**: Every API response with a status of 400 or above now raises `Geocodio::Error`. Earlier versions returned the error body as a normal hash. This includes a single address with no match (`unable_to_geocode`). `downloadList` and `downloadDistanceMatrixJob` raise too, and no file is written on an error. Batch requests still return normally when single addresses fail.

  Before:
  ```ruby
  response = geocodio.geocode(["1109 N Highland St"])
  if response["error"]
    warn response["error"]
  end
  ```

  After:
  ```ruby
  begin
    response = geocodio.geocode(["1109 N Highland St"])
  rescue Geocodio::Error => error
    warn "#{error.status} #{error.code}: #{error.message}"
  end
  ```
- A response body that is not JSON now raises `Geocodio::Error` instead of `JSON::ParserError`
- Added `balance`, which returns the remaining lookups, credits and usage limit from the latest response that reported them

## [2.4.0] - 2026-12-01
- Updated default API version to v2.2

## [2.3.0] - 2026-10-30
- Documented AU support, including AU-specific appends (`au-census`, `au-demographics`, `au-housing`, `au-income`, etc.) and an AU address in the batch geocoding example
- Added a spec covering AU-specific field appends

## [2.2.0] - 2026-10-12
- Added the `calculation_type` option to `distanceMatrix()` and `createDistanceMatrixJob()`. Pass `calculation_type: :pairs` to measure each origin only against the destination at the same position, instead of the default full matrix (`:matrix`)

## [2.1.0] - 2026-10-06
- Documented UK support, including UK-specific appends (`uk-westminster`, `uk-devolved`, `uk-local`) and a UK address in the batch geocoding example
- Added a spec covering UK-specific field appends
- Updated README response examples to the API v2 shape (no top-level `input` object)
- Documented the API's `_warnings` response key, including where warnings appear on single, batch, per-result, error, Lists API and distance matrix job responses
- Added specs locking in `_warnings` passthrough on every response shape

## [2.0.0] - 2026-07-15
- **SECURITY**: Require `faraday >= 2.14.3` to address [CVE-2026-54297](https://github.com/advisories/GHSA-98m9-hrrm-r99r) — uncontrolled recursion in `Faraday::NestedParamsEncoder` allowing a stack-exhaustion denial of service via deeply nested query parameters.
- **BREAKING**: Raised `required_ruby_version` to `>= 3.0.0`. The patched Faraday 2.14.3 requires Ruby 3.0+, so Ruby 2.6/2.7 (both end-of-life) are no longer supported.
- Declared `faraday`, `faraday-follow_redirects`, and `csv` as explicit runtime dependencies in the gemspec. `faraday` and `faraday-follow_redirects` were previously only present in the development `Gemfile`, so the published gem carried no version constraint; `csv` is used at runtime and stopped being a default gem in Ruby 3.4.
- Bumped vulnerable transitive development dependencies to clear all outstanding advisories: `addressable` 2.8.1 → 2.9.0 ([GHSA-h27x-rffw-24p4](https://github.com/advisories/GHSA-h27x-rffw-24p4)) and `rexml` 3.2.5 → 3.4.4 ([GHSA-2rxp-v6pw-ch6m](https://github.com/advisories/GHSA-2rxp-v6pw-ch6m) and related). These are test-only and are not shipped with the gem.
- Updated the CI matrix to Ruby 3.0–3.3.

## [1.0.0] - 2026-06-05
- **BREAKING**: Migrated to Geocodio API v2 (base URL changed from `v1.11` to `v2`)
- **BREAKING**: Removed the top-level `input` object from `/geocode` and `/reverse` responses. The parsed address now lives in `results[].address_components`.
- **BREAKING**: Renamed keys inside `address_components` and `address_components_secondary`:
  - `zip` → `postal_code`
  - `state` → `state_province`
  - `secondaryunit` → `unit_type`
  - `secondarynumber` → `unit_number`

## [0.7.0] - 2026-03-12
- Updated default API version to v1.11

## [0.6.0] - 2026-02-24
- Updated API endpoint from v1.9 to v1.10

## [0.5.0] - 2026-01-06
- Added Distance API support:
  - `distance()` - Calculate distances from single origin to multiple destinations
  - `distanceMatrix()` - Calculate full distance matrix (multiple origins x destinations)
  - `createDistanceMatrixJob()` - Create async distance matrix jobs
  - `distanceMatrixJobStatus()` - Check job status
  - `distanceMatrixJobs()` - List all distance jobs
  - `getDistanceMatrixJobResults()` - Get completed job results
  - `downloadDistanceMatrixJob()` - Download results to file
  - `deleteDistanceMatrixJob()` - Delete a job
- Enhanced `geocode()` and `reverse()` with optional distance parameters
- Support for multiple coordinate formats (string, array, hash) with optional IDs
- Support for driving mode with duration estimates
- Support for distance filtering options (max_results, max_distance, etc.)
- Updated API endpoint from v1.8 to v1.9

## [0.3.0] - 2025-5-20
- Updated API endpoint from v1.7 to v1.8

## [0.1.1] - 2023-1-17
- Fixed CHANGELOG link typo

## [0.1.0] - 2023-1-11
- Initial release
