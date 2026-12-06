# Changelog

## Unreleased

- Fix issues #1–#3: choose numeric table formats only for numeric columns,
  verify native Qt builds in a private per-user cache, and support angular v4
  snapshots directly in Influence and Workspace exports without reindexing curves.

- Remove the redundant `demo_waterMirror` compatibility launcher; launch the
  application with `run_water_mirror`.

- Keep complete table values and elide them at paint time in Octave Qt;
  resizing columns reveals more digits/text without refreshing Data. Disable
  wrapping and retain full selected-cell values in tooltips.
  Preserve the policy across Qt widget rebuilds and data updates.

- Replace parallel-sensor text lists with separate direction fields and a numeric
  coordinate/length table, row operations, display units and inline validation.

- Draw Octave sensors in a camera-linked foreground layer above the tank;
  draw intersection markers and labels after sensor lines with white
  backgrounds, and reduce the tank wireframe width to 0.25 points.

- Faster Influence grids: batched exact clipped-wall volume/area integration,
  safeguarded Newton seeded from calibration brackets, and numeric sensor
  batches. Root tolerances, volume plateaus, missing samples and Stop remain
  supported; working arrays and cancellation checks are bounded by chunks.
- Independent response/geometry equivalence tests on nonconvex, hollow and
  translated meshes, with cancellation and partial-calibration coverage.

- Faster calibration in MATLAB/Octave: batch numeric sensor readings, vectorize
  one-sided sensitivities, and omit unused section centroids/contours. Sample
  grids, contact tolerances, stored fields and cancellation boundaries remain.
- Calibration equivalence and cancellation regressions, including parallel
  sensors, endpoint contact and translated coordinates.

- Visible interior sensors in Octave: render the tank as a light wireframe
  instead of a closed translucent patch; add a rendered-pixel regression.

- GNU Octave 11.3.0 support: Qt application controls, workspace selection via
  panels, and numerical use from octave-cli without additional packages.
- Named-column struct exports on Octave, with native MATLAB tables retained.
- Portable test failure reports, explicit MATLAB v7 calibration exports and
  regression checks for the compatibility helpers.
- Empty plot cleanup and a fixed model color key to avoid Octave 3D legend
  layout callbacks after window deletion.
- Octave launch instructions and documented differences from MATLAB.

## 0.1.0 — initial release (prepared)

- Hydrostatic free-surface computation on triangulated tank boundaries, without
  a volumetric mesh, using direct volume matching and an ODE method.
- STL import, synthetic example geometry and MATLAB graphical interface.
- Linear level-sensor simulation, validation and parallel batch entry.
- Calibration, one-sided sensitivity limits, blind-zone analysis, and liquid
  center-of-mass calculation.
- Angular curves and three-dimensional calibration surfaces.
- Project persistence, CSV/MAT export, display units and solver diagnostics.
- MATLAB regression tests and an independent Python numerical validation script.
- Apache-2.0 licensing and disclosure of entirely AI-agent implementation.

The latest MATLAB test suite still needs runtime verification. No active
maintenance is planned.
