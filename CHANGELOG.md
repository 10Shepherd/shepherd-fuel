# Changelog

All notable changes to shepherd-fuel. Versions follow [Semantic Versioning](https://semver.org/).

## 1.3.0

### Added
- `Config.JerryCan.startingFuelCooldown`: minutes before the same player gets another full jerry can when `startingFuel` is set. Default 10, `0` for no limit.

### Fixed
- The server only registers a jerry can when the player is holding one.

## 1.2.0

### Added
- Discord staff log through the `shepherd_fuel_log_webhook` convar, set up in `Config.StaffLog`.

### Changed
- Refuelling shows a progress bar instead of a progress circle.
- The license includes the Commons Clause.

## 1.1.0

First tagged release.
