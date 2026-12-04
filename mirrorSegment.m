function result = mirrorSegment(mesh,n,h,p0,p1,tol)
% MIRRORSEGMENT Free-surface position along a segment in the closed cavity.
% The prepared mesh is mandatory. A segment that leaves the original
% cavity is rejected before the plane intersection is computed.
% Optional tol (metres) applies to both containment and plane contact.
% With omitted tol each calculation uses its scale-dependent default.
if nargin<6, tol=[]; end
[inside,tOutside]=meshContainsSegment(mesh,p0,p1,tol);
if ~inside
    error('mirrorSegment:OutsideCavity', ...
        'Segment leaves the original tank cavity at t=%.17g (0=start, 1=end).',tOutside);
end
result=planeSegment(n,h,p0,p1,tol);
end
