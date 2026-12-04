# Water mirror — triangulated tank

## Run (MATLAB)

```matlab
demo_waterMirror                              % built-in stepped tank, 156 triangles
demo_waterMirror('examples/rounded_tank.stl')  % rounded elliptical tank, 1024 triangles
demo_waterMirror('tank.stl')                   % custom STL (coordinates in metres)
test_waterMirror_mesh                          % numerical checks without GUI
test_readTankSTL                               % ASCII/binary STL reader checks
```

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
Use the history selector to switch between accepted integration steps and direct
root evaluations. ODE drift sampling is optional and is never fed back to the solver.
Timing excludes drawing and diagnostic volume sampling; ODE horizontal initial
root cost is reported separately (cached for unchanged volume). Direct steps are
updates of h, while combined calls include the initial/final evaluations. RHS
calls include intermediate evaluations and rejected attempts; rejected steps are
not separately counted. One combined call is not necessarily equal in cost to one
section call.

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

## Verification

MATLAB/Octave were unavailable in the authoring runtime. The MATLAB tests and GUI
have not been executed. `validation_python.py` is an independently runnable Python
translation of the formulas and algorithms, compared with the analytic box clipping
method (requires numpy and scipy). It tested 250 random plane sections, coplanar
horizontal sections and 42 angle/fill combinations. For those cases the maximum
volume error was 1.58e-10 m^3 (direct) and 1.58e-7 m^3 (SciPy RK45), maximum h
agreement error 1.13e-6 m, maximum direct calls 11. These are not MATLAB timings or
MATLAB test results. The MATLAB test includes an inner-void geometry and complementary
volume checks in addition to the ODE comparison.
