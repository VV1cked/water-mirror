# Water mirror

[![License: Apache 2.0](https://img.shields.io/badge/License-Apache_2.0-blue.svg)](LICENSE)

Water mirror is an experimental engineering tool for hydrostatic analysis of
tanks described by triangulated cavity surfaces. It calculates liquid levels,
simulates linear level sensors, builds calibration characteristics and evaluates
the liquid center of mass for different tank orientations and fill volumes.
The numerical methods integrate over the boundary without a volumetric mesh.
The application runs in MATLAB and GNU Octave 11.3.0. See the
[MATLAB launch instructions](#run-matlab), [Octave launch instructions](#run-gnu-octave)
and [verification status](#verification).

**AI-generated project:** This project was implemented entirely by an AI agent
under human direction, including the mathematical algorithms, source code,
MATLAB/Octave interface, tests, documentation and demonstration geometry.

**Maintenance status:** This is a completed experimental prototype, provided
as-is. Active development is not planned. Issues and contributions are welcome,
but there is no commitment to respond, review, merge changes or provide support.
Do not rely on this software for safety-critical engineering decisions without
independent verification and validation for the intended application.

## Requirements

- MATLAB for the application and MATLAB tests; no additional toolbox is intended
  to be required. The minimum supported MATLAB release has not been established.
- Alternatively, GNU Octave 11.3.0 with Qt graphics for the application. The
  numerical API and non-graphics tests also run in `octave-cli`. No Octave Forge
  packages are required. Older Octave releases have not been verified.
- Python 3 for regenerating the synthetic STL example (standard library only).
- NumPy and SciPy only for the optional independent Python numerical validation.
  Install with `python -m pip install -r tools/validation/requirements.txt`.

MATLAB is proprietary and is not distributed with this project. NumPy and SciPy
are separate BSD-licensed dependencies; their code is not bundled here.

## Run (MATLAB)

From the repository root (or with the root on the MATLAB path), launch the
application with `run_water_mirror.m`. It registers the source directories
for the current MATLAB session without changing the working directory or
saving the MATLAB path. For direct use of numerical functions or previously
exported function handles in a fresh session, run `setup_water_mirror` first.
The `demo_waterMirror_boxes` example uses an independent analytic
footprint method requires a positive vertical normal component; its narrow
angle sliders are intentional and are not a limit of the mesh application.

```matlab
run_water_mirror                              % built-in stepped tank, 156 triangles
run_water_mirror('examples/rounded_tank.stl')  % rounded elliptical tank, 1024 triangles
run_water_mirror('tank.stl')                   % custom STL (coordinates in metres)
run_water_mirror_tests                         % all regression tests, including GUI
run_water_mirror_tests(false)                  % numerical/non-graphics tests only
setup_water_mirror(true)                       % enable individual tests below
test_waterMirror_mesh                          % numerical checks without GUI
test_tankAttitude                              % configurable attitude axes and large angles
test_tankInertiaCalibration                    % direction grid, reference angles and calibration
test_tankSumCalibration                        % weighted signal, inverse branches and workspace export
test_tankDataTable                             % named-column export compatibility
test_tankQtCachedBuild                         % native cache integrity/publication (Octave)
test_readTankSTL                               % ASCII/binary STL reader checks
test_mirrorSegment                             % segment and cavity containment checks
test_meshContainsSegment                       % containment checks only
test_tankSensors                               % sensor validation and readouts
test_calibrateTank                             % calibration, cancellation and CSV
test_calibrationGeometry                       % contour-free moments and cancellation
test_calibrationSensorReadings                 % batch readings, contact and parallel sensors
test_meshVolumeAreas                           % batched exact volume/area integration
test_tankResponseInfluence                      % Influence equivalence, plateaus and Stop
test_drawTankSensors                           % hidden graphics cleanup regression
test_tankSensorRendering                       % visible sensor pixels through the tank
test_tankProject                               % project persistence round trip
test_prepareParallelSensors                    % common-direction batch entry
test_waterMirrorWorkspace                      % workspace graphics smoke test
test_tankCalibrationCoverage                   % blind interval and coverage tests
test_tankMassCenterMotion                       % centroid displacement analysis
test_tankDisplayUnits                           % presentation unit factors
test_tankAngularSlice                           % equal-volume angular comparison
test_tankCalibrationPlotGrid                    % angle curves and volume-angle surfaces
test_calibrationPlotPanel                       % GUI axes, surface and spacing smoke test
test_repositoryLayout                          % path resolution outside the repository
```

## Run (GNU Octave)

Tested target: GNU Octave 11.3.0, the current stable release listed on the
[official download page](https://octave.org/download.html) on 2026-12-04.
Open the Octave GUI, change to the project root and run:

```matlab
run_water_mirror
run_water_mirror('examples/rounded_tank.stl')
run_water_mirror('tank_project.mat')
run_water_mirror_tests          % includes graphics; requires Qt
```

After updating the source files, save the current project and restart Octave
before reopening it. This reloads edited functions and GUI callbacks. Existing
project and calibration MAT files remain supported; recalculation is needed to
measure the performance of the updated numerical code.

The launcher selects Qt. A CLI-only executable has no Qt toolkit and cannot
render the application's controls; start the installed Octave GUI instead.
On Windows use the official Octave shortcut/launcher, which sets up its Qt
libraries, rather than invoking `octave-gui.exe` directly from its bin directory.
Single-line table rendering uses a small Qt adapter, compiled automatically on
first GUI launch and cached per user (`%LOCALAPPDATA%/water-mirror/qt` on Windows,
`$XDG_CACHE_HOME/water-mirror/qt` or `~/.cache/water-mirror/qt` on POSIX).
POSIX cache directories are created with mode 0700; foreign ownership, symlinks
and unsafe permissions/ancestors are rejected. Only complete builds are published, and binary
SHA-256 hashes are verified before reuse. Build keys include the native source,
Octave/platform, compiler version/flags and complete Qt header version. The official
Windows distribution includes the compiler and Qt headers. Other installations
need `mkoctfile`, a C++ compiler, `pkg-config` and development headers for the same
Qt major version as Octave. If the adapter cannot build, the GUI reports a warning
and uses native tables with complete cell data; their wrapping policy is unchanged.
For calculations without a desktop, from the project root:

```sh
octave-cli --quiet --eval "run_water_mirror_tests(false)"
```

`setup_water_mirror` enables the same numerical API shown below. Paths remain
local to the session. Model, Calibration and Solver diagnostics are selected
using a workspace dropdown above panels in Octave; MATLAB retains native tabs.
The application uses classic Qt controls, including editable sensor tables.
The model uses a fixed color key instead of Octave's 3D legend to avoid stale
layout callbacks when project windows are deleted and reopened.

Octave has no built-in MATLAB `table`. The Table workspace export and
`tankSumSegments` therefore return a scalar struct of named column arrays:
`T.V_m3`, for example, is a numeric column, and
`T.Properties.VariableNames` lists columns in order. Use `numel(T.V_m3)` for
its row count. Logical columns and numeric NaN/Inf are preserved. In MATLAB
these exports remain native tables. Function exports use the same callable API
in both environments and need the source directories on the session path.
Project and calibration MAT files are explicitly written in MATLAB v7 format;
CSV remains unchanged. Exported function handles should be recreated from the
saved calibration rather than used as a cross-runtime persistence format.
No Octave Forge packages are required.

| Feature | MATLAB | GNU Octave 11.3.0 |
| --- | --- | --- |
| Desktop application | Native tabs | Qt panels with workspace selector |
| Tank appearance | Translucent surface | Light wireframe with visible interior sensors |
| Table workspace export | Native table | Struct of named column arrays |
| Numerical API and function export | Supported | Supported |
| Project/calibration files | MATLAB v7 MAT | MATLAB v7 MAT |
| Non-graphics test command | `run_water_mirror_tests(false)` | Same command, including in `octave-cli` |

Octave may warn that legend location `best` falls back to `northeast`.
Octave displays the cavity as a light wireframe: filled transparent faces can
occlude interior sensors in its OpenGL renderer. MATLAB retains the translucent
surface. Font rendering depends on the Qt/OpenGL environment.
In Octave, sensors use a separate foreground axes synchronized with the model's
camera, limits and viewport. Intersection markers and sensor labels draw above
the tank wireframe, with white backgrounds for legibility. The wireframe uses
0.25-point lines; sensor coordinates and saved numerical data remain unchanged.

### Performance

Calibration uses batch numeric sensor readings and vectorized one-sided
sensitivities. It skips section centroid/contour construction that calibration
does not consume. The sample grid, geometric integration, contact tolerances,
stored fields and cooperative cancellation boundaries are preserved. In a
profiled Octave 11.3.0 CLI check of the rounded tank (1024 triangles, 3 sensors,
6 directions, 51 requested levels, 310 actual samples), elapsed time decreased
from 4.66 s to 1.63 s; all saved curve fields matched the pre-optimization result
exactly in that case. These are local benchmark timings, not a GUI runtime
guarantee; direction count, mesh size and sensor count still affect runtime.

Influence evaluates its common volume grid with batched exact clipped-wall
integrals. Existing calibration samples seed safeguarded Newton brackets;
sensor responses are evaluated at the solved planes, without interpolating
readings or changing the root residual tolerance. Working arrays are chunked,
and Stop is checked between geometry chunks and Newton iterations. In a local
profiled CLI check with the same rounded tank, 3 sensors, 6 directions and 51
common volumes, Influence decreased from 5.15 s to 0.30 s (about 17 times faster).
The maximum difference from the original independent per-sample solver was
5.1e-8 percentage points; the volume residual criterion is unchanged. This
measures the numerical calculation; Qt drawing/table rendering costs are separate.

| Profiled calculation | Before | After | Speedup in this case |
| --- | ---: | ---: | ---: |
| Calibration, 310 actual samples | 4.66 s | 1.63 s | 2.9x |
| Influence, 51 common volumes per direction | 5.15 s | 0.30 s | 17x |

## Repository layout

```text
run_water_mirror.m          Application launcher
setup_water_mirror.m        Session-local MATLAB path setup
run_water_mirror_tests.m    Standalone regression test runner
run_sensor_response_example.m  Workspace example launcher (script)
README.md                   Usage, numerical model and verification
CHANGELOG.md                Change history
CONTRIBUTING.md             Contribution guidelines
LICENSE                     Apache-2.0 license
CITATION.cff                Citation metadata
.gitignore                  Local project/export and build artifact exclusions
src/
  geometry/                 Mesh geometry, hydrostatic solvers and built-in tank
  attitude/                 Roll/pitch frames and inertia directions
  sensors/                  Sensor geometry, containment and readings
  calibration/              Calibration, inverse, sensitivity and plot data
  io/                       STL, project persistence and data/Workspace exports
  ui/                       MATLAB/Octave application, controls and display helpers
    native/                 Qt table adapter source (compiled cache lives outside repo)
tests/                      MATLAB/Octave numerical and graphics regressions
examples/                   Analytic demo, Workspace example scripts, STL and generator
tools/validation/           Independent Python numerical validation
```

Source function names and signatures are unchanged; the launcher delegates to
`src/ui/waterMirrorApp.m`. The low-level `planeSegment` helper is now in
`src/sensors/` so tests outside the source directory can exercise it directly.
Applications should use `mirrorSegment` for cavity-validated segment queries.
The tests use paths relative to their own files, not the current directory.

## Application overview

The GUI retains two angle sliders, target volume slider and exact volume entry,
reset angles, and iteration diagnostics. Select Both, ODE only, or Direct only.
Blue solid contours/section centroid = ODE; orange dashed contours/section centroid = direct.
The blue filled diamond and orange outlined square mark the liquid mass centers;
the coordinate panel reports both centers in tank coordinates and their distance.
Uniform liquid density is assumed. The empty tank has no mass center; the full
tank displays its volume centroid even though no free surface exists.
Mass-center postprocessing is outside solver timing and is not run inside the iterations.
A mass-center failure does not invalidate an already drawn free surface. The GUI
reports the failed stage; the Command Window prints the original exception,
source stack and resolved geometry function paths. If an old copy shadows the
updated files, use `which meshGeometry -all` and `which meshMassCenter -all`.
The workspaces are **Model**, **Calibration**, and **Solver diagnostics**.
Model opens initially and uses the former Sensors layout: the 3D view and
model controls on the left, sensor geometry and readings tables on the right.
The model graphics remain permanently attached to Model. Calibration has settings at
left and plots/table at right. Select a calibration table row and use Show
selected sample in Model to apply its actual volume and angles (disabled for
stale results). Selecting a sensor table row highlights its geometry without
re-solving the tank. The status bar reports volume and valid sensor count.
Use the history selector on Solver diagnostics to switch between accepted integration steps and direct
root evaluations. ODE drift sampling is optional and is never fed back to the solver.
Timing excludes drawing and diagnostic volume sampling; ODE horizontal initial
root cost is reported separately (cached for unchanged volume). Direct steps are
updates of h, while combined calls include the initial/final evaluations. RHS
calls include intermediate evaluations and rejected attempts; rejected steps are
not separately counted. One combined call is not necessarily equal in cost to one
section call.

## Roll and pitch axes

Choose **Project > Attitude axes** to assign the positive roll and pitch
directions in STL coordinates. Both selectors offer signed coordinate
axes (+X, -X, +Y, -Y, +Z, -Z); the two directions must be perpendicular.
The default is roll +X, pitch +Y. The upright direction at zero angles
is their cross product (+Z by default). Changing these settings changes
the physical interpretation of the imported geometry, not the coordinates
of vertices or sensors. Direction-based calibration remains physically valid;
only its reference roll/pitch values change.

The convention is conventional ordered roll and pitch: in the right-handed
attitude frame B=[roll,pitch,up], R=Ry(beta)*Rx(alpha). Positive angles
follow the right-hand rule; alpha is roll and beta is pitch. The free-surface
normal in STL coordinates is B*[-sin(beta);cos(beta)*sin(alpha);
cos(beta)*cos(alpha)]. Rotations do not commute. At pitch +/-90 degrees,
roll does not change the normal; this is a coordinate degeneracy, not a
limit of the geometry solver.

Both Model sliders default to -180 to +180 degrees and expand if a saved
or selected reference angle lies outside that interval. Degree-based Model computations use
equivalent principal angles, including the Model ODE path from zero; stored
angles retain the original values. Model also reports the effective inertia
direction I=-n in STL coordinates. Explicit paths
passed in radians to waterMirror are not reduced.

The optional final arguments of waterMirror and calibrateTankDirections accept a
two-element vector of signed axis codes (+/-1=X, +/-2=Y, +/-3=Z); omitted
arguments preserve the +X/+Y default. Projects and calibration snapshots
store attitudeAxes. CSV includes roll_axis and pitch_axis signed codes and Ix,Iy,Iz.

## Rounded tank

The example has an elliptical cylindrical barrel (1.5 m long, 0.9 m wide,
1.0 m high) and two ellipsoidal endcaps (each 0.6 m deep), overall length
2.7 m. The x axis runs along its length, z ranges from 0 to 1 m.
The triangulated volume is 1.6099498746 m^3; the smooth analytic volume is
1.6257741982 m^3 (mesh underestimates by 0.9733%). The STL represents only
the internal cavity; 514 vertices, 1024 triangles, 1536 manifold edges.
Generate it again with `python examples/generate_rounded_tank.py`.

## API

```matlab
[P,T] = readTankSTL('examples/rounded_tank.stl');
mesh = prepareTankMesh(P,T);
n = [0;0;1];
Vtarget = .4*mesh.capacity;
ref = meshLevel(mesh,n,Vtarget);
assert(ref.converged);
sol = waterMirror(@(nn,h)meshSection(mesh,nn,h),ref.h,[0;0],[.2;.3]);
direct = meshLevel(mesh,sol.nFinal,Vtarget);
[c,A,V,segments,g] = meshGeometry(mesh,sol.nFinal,sol.hFinal,'both');
[gDirect,VDirect] = meshMassCenter(mesh,sol.nFinal,direct.h);
```

`prepareTankMesh` caches face normals and capacity, welds exact duplicate vertices,
checks edge incidence/orientation, and rejects degenerate triangles/nonpositive
signed volume. It does NOT repair holes, weld nearly coincident vertices, detect
all self-intersections/nonmanifold vertices or check nested-shell orientation.
The STL must describe the **inner liquid cavity**, not solid tank walls, be closed,
consistently outward oriented, non-self-intersecting, with any inner holes oriented
inward relative to the enclosing shell. STL units are not standardized; scale the
vertices yourself (e.g. divide mm by 1000). The GUI uses the bundled `readTankSTL` reader (ASCII and little-endian binary STL),
without MATLAB's built-in `stlread` or additional toolboxes. The reader retains
face winding and ignores stored normal vectors; `prepareTankMesh` welds exact
duplicate vertices and validates topology. Arrays P,T may also be used without STL.
Older MATLAB releases have not yet been runtime-tested.

`meshGeometry` accepts a unit normal and global plane offset; wet side <= h.
Section moments use a sum over directed intersection segments. The clipped wall
flux uses an exact affine triangle integral. The optional fifth output `g` is the
volume centroid in global tank coordinates; `meshMassCenter(mesh,n,h)` returns
`[g,V]` without computing section moments. For uniform density this is the center
of mass. With local coordinates q and s=n'*q-h_local, integrate the wall flux of
n*(s*q_i - s^2*n_i/2) for each component i. Its divergence is q_i and its flux
on the free surface vanishes. The quadratic flux is integrated exactly on each
clipped triangle. No volumetric mesh or assembled cap is required. The demo surface is constructed from exact box boundary rectangles;
its contour rendering uses line segments rather than filling arbitrary polygons.
At coplanar faces the wet-side convention returns the right-hand section (in h).
At a zero-area section or nonregular level, the solver reports failure rather than
inventing a centroid. Empty/full are handled separately in the GUI. A common
hydrostatic level is assumed (no trapped gas, isolated liquid or overflow). Geometry
and numerical precision limit accuracy; very small fills, nearly degenerate or
very ill-conditioned STL geometry may require additional robustness work.

`demo_waterMirror_boxes` is the previous analytic geometry example; the mass-center
visualization is in the main mesh-based demo (including its built-in stepped tank).


## Free surface relative to an arbitrary segment

```matlab
p0 = [.5; .4; 0];
p1 = [.5; .4; .9];
n = [0;0;1];
sol = meshLevel(mesh,n,.4*mesh.capacity);
assert(sol.converged && isfinite(sol.h));
r = mirrorSegment(mesh,n,sol.h,p0,p1);
% For ODE: mirrorSegment(mesh,ode.nFinal,ode.hFinal,p0,p1).
% To check the geometry independently of liquid fill:
[inside,tOutside] = meshContainsSegment(mesh,p0,p1);
```

The public `mirrorSegment` now requires the prepared mesh as its first argument.
It rejects segments not wholly contained in the original closed cavity with
`mirrorSegment:OutsideCavity`, before computing their free-surface intersection.
Boundary contact is allowed. The old plane-only implementation is private.
`meshContainsSegment` clips the segment against every triangle's boundary prism,
then checks the solid-angle winding number in each uncovered parameter interval.
It checks the entire segment, not just endpoints; it supports nonconvex cavities,
internal voids and coplanar wall segments. The separate function returns a
boolean and a witness parameter tOutside on failure (NaN on success).
No additional hydrostatic solver calls are required.
The result contains `status` (crossing, touching, coplanar, below, above),
`t` in [0,1], `point` (3x1), `distanceFromStart`, `signedDistances`
(positive above the surface), `depths` (positive below), `endpointSide`
(-1 below, 0 on, +1 above), `length`, `wetInterval` in segment parameter
coordinates, `wetLength`, `dryLength`, `wetFraction`, and `tolerance`.
No unique intersection gives NaN for t, point and distanceFromStart.
For a nonzero coplanar segment, the full segment lies on the boundary of
the closed wet half-space; its wetLength is its length, not a positive
physical immersion depth. A zero-length segment on the plane is a touching
point (t=0); wetFraction is NaN for any zero-length segment. No wet points
gives wetInterval=[NaN NaN]. An optional sixth argument sets the absolute
distance tolerance in metres; the default is 16 ulps at the coordinate/offset
scale. Classification snaps distances within tolerance to zero, while the
returned signed distances are raw. Points close to the plane may therefore
be classified as touching within tolerance.
A finite plane is required: empty/full tank states from meshLevel return
the lower/upper limiting plane offset, respectively, and zero area. These
are not physical free surfaces; the caller must use empty/full sensor states. For an actual immersed
sensor the segment must lie inside the original cavity (wet or dry).
The explicit tolerance is shared by the plane and containment checks; when
omitted the containment boundary tolerance is 64 ulps of the cavity coordinate
scale. The tolerance band is defined by the expanded face-plane and three
edge half-spaces, not exact Euclidean distance to the triangle. Narrow gaps
within numerical tolerance can be accepted; ill-conditioned winding numbers
or unresolvable parameter gaps raise diagnostic errors. The test assumes a
valid oriented watertight manifold surface, as elsewhere in the model.
See the Model tab for interactive placement and readings.


## Interactive level sensors

The Model tab lets you add and delete any number of ideal linear sensors and
edit their six endpoint coordinates (metres in the tank frame). Add sensor
creates an incomplete row; fill in all six cells. Select a row before Delete
selected. Add examples tries three vertical segments at 20%, 50%, 80% of the
bounding-box length and spanning 25–75% of its height; only valid segments
are added. Some complex tanks may admit none. Existing identical examples
are not duplicated. Add parallel sensors provides separate dx, dy and dz fields
(normalized automatically) and a numeric table with X0, Y0, Z0 and Length columns.
Add, duplicate or delete rows; choose one common length or edit each row's length.
Coordinates and lengths use the current display units (m or mm); decimal points
and commas are accepted. Validation errors stay in the dialog and preserve the
entered values. The batch is validated atomically, then stored as ordinary
endpoint segments with stable
IDs. Arbitrary individual endpoints remain editable. Collinear starts are
allowed but not required. No dragging or persistent group constraint.

The geometry column reports validity. An invalid, zero-length or incomplete
sensor has no readings and is not drawn. On STL import the existing coordinates
are retained and revalidated, not rescaled. The table shows each active method's
wet/dry lengths, wet percentage, intersection parameter, distance from P0,
intersection coordinates and signed endpoint depths (positive below the mirror).
Tables retain complete cell values and show them on one line, eliding the end
when a column is narrow. Widening the column reveals more characters immediately.
Select a cell to expose its full value in the table tooltip.
Stored coordinates, calculations and exports retain their original precision.
The grey line is the complete valid sensor; blue solid and orange dashed portions
are the wetted lengths for ODE and Direct. Circles and squares denote unique
surface intersections; labels S1, S2, ... identify sensors. The Show in 3D
checkbox hides only the drawings. Each redraw clears all prior sensor graphics
(including objects with hidden handles) from their dedicated group. In Both mode the two sets of results may
overlap. At empty/full fill there is no intersection, but valid sensors read
0%/100%. A coplanar sensor follows the closed wet half-space convention; no
unique intersection or positive physical immersion depth is implied.
A failed solver displays unavailable readings, not old values. Disabled
methods are omitted from the table. Readings are geometric, not electrical
calibration, and are not estimates of total tank fill.

Geometry validation is cached after editing or replacing the STL. Angle/volume
changes update only the ideal readings; sensor edits and the visibility switch
do not rerun the hydrostatic solvers. No additional MATLAB toolbox is used.

```matlab
xyz = [.5 .4 .1 .5 .4 .9; 1.8 .4 .25 1.8 .4 1.15];
sensors = prepareTankSensors(mesh,xyz); % rows: P0 then P1
readings = readTankSensors(sensors,n,sol.h,'plane');
% 'empty', 'full', 'unavailable', 'disabled' do not require a finite h.
```

The prepared array must only be reused for the same mesh and coordinates.
The public single-sensor mirrorSegment API still performs its own containment
check. Sensor placement is saved with the project (not in STL); edit
coordinates directly rather than dragging in the 3D plot.


## Calibration prototype

Open the Calibration tab after arranging sensors. All listed sensors must be
valid; incomplete or invalid rows must be fixed/deleted first. Choose the
range input mode in Calibration settings. Direction cosines accepts start/end/step
for the three dimensionless components Ix,Iy,Iz of the effective inertia
direction in STL coordinates, and the number of uniform h samples per
direction (default 51). Components lie in [-1,1] and their squared sum
is one. The grid samples all three coordinate-pair charts: for each
pair of requested component values, both signs of the third component
are derived from the unit-sphere equation and filtered by its bounds.
Duplicate directions are removed; the derived component is not required
to coincide with an input step. The positive free-surface normal is
n=-I, where I is a unit vector pointing into the liquid. No zero-vector
equilibrium or acceleration magnitude is modeled.

The alternative Roll / pitch / yaw (deg) mode accepts three angular ranges.
Angles use the project attitude axes and standard Euler order Rz(yaw)*Ry(pitch)*Rx(roll).
For vertical effective inertia yaw is a rotation about the world vertical and
cancels from R.'*ez; it does not add directions or redundant calibration work.
The grid is converted to unique unit inertia directions before calculation;
angular steps are never treated as cosine steps. Both input range tables and
the active mode are saved in the project. Exports in angular mode retain the
component bounding box of the generated samples (not an exact continuous
angular-domain boundary). Direction labels show canonical equivalent roll,
pitch and reference yaw=0 in degrees followed by (Ix,Iy,Iz).

There is no application-defined upper bound on the number of directions,
height samples, sensor readings or plot points. Heights require an integer
sample count of at least two; range steps must be positive. Computation and
storage are subject to the normal limits of the MATLAB/Octave runtime.

Run calibration takes a snapshot of the current cavity and sensor configuration.
For each direction it samples the exact STL volume and sensor readings at uniform h
levels plus all sensor endpoint projections. This produces a nonuniform
volume grid; no hydrostatic root solve or volume interpolation is used.
The empty/full endpoints have exact volumes, 0/100% sensor readings and
zero physical mirror area. Direct/batched level solvers return finite limiting
plane offsets at empty/full volumes. Mass center at zero volume and the
left sensitivity at zero volume remain undefined (N/A), never invented zeros.
Sensitivities use geometric section limits,
not the displayed zero area at these endpoints.

Stop is cooperative: it discards the unfinished direction and retains
complete directions. The popup selects a completed direction. The plot offers wet
percentage, wet length, h versus volume, sensitivity dL/dV and active sensor
count; the table contains raw samples. Lines between sample markers are only
visual guides, not an interpolation model (especially for parallel sensors,
which may jump). Version 3 calculates both one-sided sensitivity limits with
respect to volume. In an active interval the limit is L/(A_side*abs(n dot
(P1-P0))); saturation gives zero. Section limits are computed using the
oriented mesh (reverse normal for the left limit); for a flat volume
interval the nearest varying branch is used. A genuine jump or vanishing
section with nonzero slope can give an infinite limit, explicitly preserved.
At projected vertex planes, area limits within 128 ulps of the squared mesh
scale are treated as zero; positive regular sections retain their area.
Vertex coincidences use a coordinate-scaled roundoff tolerance.
The primary sensitivity is the right limit, except at full volume where
the left limit is used. The MAT fields sensitivityLeft and sensitivityRight
store both; NaN is reserved for a nonexistent side outside [0,capacity].
The table labels absent sides N/A and infinite limits +/-Inf. Calibration
version 4 also stores massCenter (Gx, Gy, Gz in tank coordinates) at every
sample. Empty fill has no center; full fill uses the volume centroid. The
coordinate and spatial trajectory plots, table, MAT/project and CSV share
these values. The center is computed in the existing geometry pass.
The plot offers
both sides separately; infinite values are omitted from finite plot axes.
Active count counts finite positive primary sensitivities, not a proof of
inverse identifiability. Geometry and sensor edits mark existing results as a previous
snapshot; the interactive angle/volume sliders do not affect a calibration.

Save MAT stores the full result including the original mesh, sensor endpoints,
IDs, requested unit directions, data and cancellation state. Save CSV writes one row per
direction/level/sensor, including sensor coordinates, actual volume, wet length,
fraction, sensitivity and completion metadata. Area is numeric including zero;
sensitivity_status identifies the selected side. The two appended limit
columns are numeric (Inf allowed), blank only for a nonexistent side. Only completed directions
are exported. Calibration results can also be saved with the entire project. Limits: at most 200,000
estimated levels and 2,000,000 estimated sensor readings per run.

```matlab
xyz = [.5 .4 .1 .5 .4 .9];
D = tankInertiaGrid([-1 1 .25;-1 1 .25;-1 0 .25]);
cal = calibrateTankDirections(mesh,xyz,1,D,51);
exportTankCalibrationCSV(cal,'calibration.csv');
```

Inverse calibration is available for the Total signal. It preserves separate
monotone branches and event points, reports ambiguous volume ranges, and
returns no solution for unreachable signals. Polynomial fitting, interpolation
between different directions and a joint multi-sensor inverse optimizer are
not implemented. Calibration does not alter the interactive hydrostatic solvers.
See [Verification](#verification) for the MATLAB and Octave runtime test status.

## Saving and opening a project

Use the **Project** menu: Open (Ctrl+O), Save (Ctrl+S), or Save As.
A self-contained version-1 project MAT file includes:

- original triangle vertices/faces in metres (no external STL dependency);
- sensor coordinates, stable IDs, next ID and incomplete sensor drafts;
- signed roll/pitch axes, angles, actual volume, solver selection, drift diagnostics and sensor visibility;
- selected tab, history selector and 3D viewing angles (1 diagnostics,
  2 combined Model, 3 calibration; legacy index 4 also opens Model);
- calibration input settings, selected curve/metric and the full version-5
  calibration snapshot, including stopped runs and stale results.

Open validates the project and rebuilds the prepared mesh and sensor validity
before replacing the live session. It then recalculates the interactive
solution rather than persisting graphics or transient solver caches. It
restores the saved calibration without rerunning it; an inconsistent geometry
or sensor snapshot is marked stale. Opening or closing a modified project offers Save, Discard or Cancel.
The title shows * for unsaved project content. Changes to geometry, sensors,
angles, volume, solver settings or calibration inputs/results are tracked;
view-only navigation (tab, camera, plot selection and visibility) does not
mark the project dirty, but is still saved explicitly. Save/open are unavailable while calibration or
interactive calculation is running. Save writes a temporary MAT file before
replacing the destination. There is no autosave. Cancelled or failed saves do not allow replacement.

Only open trusted MAT files. Project files contain a variable named project
and are distinct from the existing calibration-only MAT export. Unsupported
versions and invalid files are rejected. Embedded version-3 calibration
snapshots are upgraded by evaluating only the missing mass-center values at
saved plane levels, keeping their sensor data; old calibration-only exports
are not project files. You can also launch directly:

```matlab
run_water_mirror('tank_project.mat')
[p,mesh,sensors] = loadTankProject('tank_project.mat');
saveTankProject('copy.mat',p);
```

## Blind-zone analysis

Calibration offers Blind zones (intervals) and Blind fraction by direction.
A blind zone is a positive-volume interval in which all ideal sensor readings
are constant. Endpoint projections partition the h domain; a nonparallel
sensor is responsive on the open interval between its endpoints. Parallel
sensor jumps are not continuous volume observability. Near-parallel
projections within the coordinate-scaled contact tolerance are treated as
parallel. Interval widths use actual STL volumes; zero-width intervals are
excluded. Adjacent equal-count intervals are merged except at parallel-sensor
step events, which may distinguish their adjacent blind intervals. The plot and table
show responsive sensor counts, total blind percentage and largest blind
interval. The unit-sphere scatter and table show completed directions only, without
directional interpolation. Select an interval to inspect its midpoint in Model
when the snapshot is current. This is coverage analysis for known angles,
not a noise threshold or a proof of joint volume/angle identifiability.

## Selection and center-of-mass analysis

Click a sensor segment, label or readout marker in the 3D view to select its
stable ID and select the sensor in Model. The selected-sensor list and table row marker
(>) stay synchronized. Selecting is not editing; no solver is rerun. Disable
camera rotation/pan tools to select individual graphic objects.

Calibration plots with volume on the horizontal axis allow a click on a
curve to select the nearest actual sample; the existing Show selected sample
in Model button opens its state when the calibration is current. No
interpolated sample is created. Select a direction table row in the blind
fraction view to open its interval detail.

Mass center displacement and Mass center distance use the full-tank
centroid as the reference. They display the three signed coordinate
differences or their Euclidean norm versus volume. The table shows these
derived values in metres, with sampled coordinate spans and maximum sampled
displacement. Empty fill is undefined, and the full fill displacement is
zero. These are sample statistics, not extrema of a continuous model.
The underlying massCenter data remain in existing project/MAT/CSV exports;
no new calibration schema is needed.

## Display units and direction slices

The Units menu selects m or mm independently of m^3 or L. Volume entry,
sensor endpoint and batch entry, model readouts, calibration tables and plots
are converted at the presentation boundary. Area uses the square of the
length factor and sensitivity uses the length factor divided by the volume
factor. The 3D model axes, STL import, solver diagnostics and all saved
numerical data (MAT, project and CSV) remain SI. Display units are saved
as optional project metadata; older projects default to SI. Changing the
display units alone does not mark the project dirty or rerun a solver.

Direction slices at fixed fill use meshLevel on the saved calibration geometry
to evaluate the requested volume directly, rather than interpolating stored
sensor readings. Roll/pitch are derived reference angles, with pitch in
[-90,90] degrees and roll chosen as zero at the poles of that parameterization.
Opening a valid row in Model applies an equivalent roll/pitch orientation.

## Calibration views and Workspace export

Choose one of five views:
- Sensor response: all individual levels in percent and the Total signal,
  defined as 100 * sum(wet lengths) / sum(full lengths), not the arithmetic
  mean of individual percentages. All ten axis modes are available.
- Inertia influence: family, min/max envelope, or deviation from the selected
  nominal direction, in percentage points. Comparisons use a common actual
  volume grid over completed directions and the selected individual or total signal.
- Calibration curve: inverse characteristic by Total level only. Open
  monotone branches and actual event points are separate; vertical branches
  are ambiguous volume ranges and skipped signals are not interpolated.
- Diagnostics: individual and total sensitivity, active count, blind zones,
  mirror area, mirror offset, wet length and one-sided limits.
- Mass properties: center, displacement, distance and spatial trajectory.

Export to Workspace creates a named MATLAB table or function handle in the
base workspace (with overwrite confirmation). The editable default name
reflects the characteristic and selected series (e.g. sensorResponse,
sensorResponse_S7, totalResponse, calibrationCurve, massCenter_X).
Influence exports identify the selected sensor or Total, e.g.
responseEnvelope_Total. Current slice adds Slice; table format adds Table
(after Slice when both apply), e.g. totalResponseSliceTable. Choose Current
slice or Full domain independently of the plotted axes. Tables retain numeric NaN/Inf,
reference angles, volume and direction components for ordinary characteristics;
inverse tables include open branch endpoints and actual event points.
Full-domain response functions take scalar SI volume and all three unit
inertia components; a selected sensor/Total returns one value, All returns
individual levels followed by Total. Other scalar characteristics use the
same signature. The inverse takes Total level in percent and returns
[Vmin Vmax] in cubic metres (equal bounds for unique volume, NaNs for no
solution); an optional second output identifies attained bounds.

```matlab
% Example names entered in the export dialog:
S = sensorResponse(0.5, 0, 0, -1);
[V, included] = calibrationCurve(50, 0, 0, -1);
```

For a complete response-curve example, export **Sensor response / Level, % / All**
as **Full domain / Function**, keeping the name `sensorResponse`, then run:

```matlab
run_sensor_response_example
```

Edit the volume range and inertia direction in `examples/example_sensorResponse.m`
for your calibration. The script opens the graph and stores results in
`sensorResponseExample` (`volume_m3`, `individual_pct`, `total_pct`). It keeps
the exported function unchanged. To call the example with your own inputs:

```matlab
setup_water_mirror
V = linspace(0, 0.5, 51); % m^3; choose a range within your tank capacity
S = demo_sensorResponse(sensorResponse, V, [0 0 -1]);
individual_pct = S(:,1:end-1);
total_pct = S(:,end);
```

The example in `examples/demo_sensorResponse.m` evaluates scalar volumes in a
loop and plots individual sensors plus Total. The unit inertia direction must
be within the exported calibration domain. Optional fourth-argument sensor IDs
label the plot in calibration order. Total is weighted by sensor lengths and
can differ from the arithmetic mean of individual percentages.

Exact geometry is the default evaluation method: it evaluates the immutable
calibration snapshot for any unit direction within the calibrated bounds
and volume range, without interpolating readings. Linear and PCHIP methods
choose the nearest sampled direction by spherical angular distance and
interpolate the monotone volume/plane-height relation, then evaluate the
sensor laws (not a smoothed interpolation across sensor jumps). Inverse
volume uses the same branch model and interpolation of V(h). Where repeated
volumes prevent unique interpolation, the forward evaluator uses exact
geometry. Nearest selects the nearest completed direction and volume sample
for forward fields; the inverse still respects the geometric signal
branches. These methods do not perform linear interpolation between
different directions. Partial results restrict function queries to completed
directions. Function handles depend on the project MATLAB functions being
on the path; they capture the snapshot rather than the live UI.

For a current slice, functions accept the variable axis or axes (volume
in m^3, directional components dimensionless). A current inverse curve
takes just the Total signal. Influence envelopes take volume only and
return [min,max] over sampled directions; a current family/deviation
returns one value per direction in snapshot order. Blind fraction accepts
three direction components; blind-zone interval functions return
[Vstart,Vend,responsive count]. No fit coefficients, extrapolation or
multi-sensor inverse optimizer are provided.

## Calibration plot axes

Select V, Ix, Iy, Iz, V-Ix, V-Iy, V-Iz, Ix-Iy, Ix-Iz or Iy-Iz.
V uses the original samples at a selected completed inertia direction.
For a single component or volume-component slice, select the fixed
transverse component and sign of the remaining component. For two
component surfaces select the hemisphere by the sign of the remaining
component and a fixed fill. This avoids combining physically different
directions at the same projected coordinates.

All plot controls are grouped above the axes. Plots update automatically
when relevant parameters change. Rebuild plot retries the current grid;
Stop cancels calculation. All sensor/component series are shown by default,
or select one in Series (including Total for sensor response). Paired-component surfaces use triangulated visual
facets over sampled projected directions; volume-component surfaces use a
common volume grid. Missing/nonfinite samples are omitted from facets and
reported in the table. These are visualization facets, not an interpolation
model for calibration readings. Data are evaluated at sampled directions
and target volumes, with reference angles and all inertia components
included in the table. Plot preferences (axes, hemisphere, fixed fill,
series and selected direction) are saved; derived plot data are not.

The former angle-based functions remain for the existing numerical
regression tests and older snapshots. The active Calibration workspace
uses version-5 direction snapshots; old angular snapshots are converted
from their stored completed normals when opened in the GUI.
`tankResponseInfluence` and `tankWorkspaceCharacteristic` also accept validated
v4 snapshots directly, using stored normals without changing curve order or
deduplicating directions. Project load/save retains the snapshot version.

## Verification

The current suite contains 28 tests: 23 numerical/non-graphics and five graphics tests.
The angular-range, empty-volume endpoint and sample-limit removal changes
are not covered by the historical runtime results below; their new
regressions still require a rerun.
All 23 numerical/non-graphics tests passed in GNU Octave 11.3.0 on Windows on
2026-12-06, including v4 project/export compatibility and native-cache integrity.
The workspace/table, parallel-sensor dialog and calibration-panel Qt tests also
passed on 2026-12-06, including mixed text/limit columns and real private-cache
build/load. All five graphics
tests passed with Qt on 2026-12-05, including the sensor foreground layer and
the numeric parallel-sensor dialog (editing, validation, units and cancellation).
Rendered visibility was checked against an opaque occluding wall, camera
rotation and viewport resizing. Sensor visibility and lifecycle tests also
passed with FLTK/OpenGL. These numerical and graphics checks were separate runs.
The CLI numerical launcher and Qt-required application diagnostic were checked.
MATLAB has not been rerun for these compatibility changes. POSIX-specific cache
ownership, permission and symlink tests are included but were not executed in
this Windows environment.
The numerical regression includes 42 angle/fill cases: maximum volume error
4.952e-7 m^3 (ODE), 4.689e-10 m^3 (direct), and maximum level difference
1.461e-6 m. These are regression results for the bundled cases, not a general
accuracy bound. An earlier
revision passed the MATLAB tests according to the project owner. The latest
revision and its new GUI/plot tests have not been independently executed in MATLAB; no particular MATLAB release or production accuracy is guaranteed. `tools/validation/validation_python.py` is an independently runnable Python
translation of the formulas and algorithms, compared with the analytic box clipping
method (requires numpy and scipy). It tested 250 random plane sections, coplanar
horizontal sections and 42 angle/fill combinations. For those cases the maximum
volume error was 1.58e-10 m^3 (direct) and 1.58e-7 m^3 (SciPy RK45), maximum h
agreement error 1.13e-6 m, maximum direct calls 11. These are not MATLAB timings or
MATLAB test results. The MATLAB test includes an inner-void geometry and complementary
volume checks in addition to the ODE comparison.

## License and contributions

The repository is made available under the [Apache License 2.0](LICENSE).
The license covers the project source, documentation, tests and synthetic
demonstration geometry to the extent that rights exist and can be licensed.
Third-party software remains subject to its own terms.

See [CONTRIBUTING.md](CONTRIBUTING.md) for the lightweight contribution policy,
[CITATION.cff](CITATION.cff) for citation metadata and [CHANGELOG.md](CHANGELOG.md)
for release notes.
