# Photo Meld — Oracle APEX Realtime Camera Game

![CI Pipeline](https://github.com/Immanuelj15/photo-meld-apex/actions/workflows/ci.yml/badge.svg)

A two-player, camera-based convergence game built in Oracle APEX.

## Repository Structure
- `db/tables/` — N-player ready database schema DDL
- `db/seed/` — Configurable parameters (`PM_CONFIG`) and similarity axes (`PM_AXES`)
- `db/packages/` — PL/SQL business logic (`PKG_PHOTO_MELD_ENGINE`, `PKG_IMAGE_GUARD`, `PKG_VISION_JUDGE`)
- `apex/` & `plugin/` — Oracle APEX application export and live camera region plugin
- `tests/` — Automated PL/SQL unit tests
- `docs/` — Architecture, calibration report, and deployment guides

## How to Run Tests
Execute `@tests/test_game_engine.sql` inside your Oracle APEX SQL Workshop or SQLcl session.