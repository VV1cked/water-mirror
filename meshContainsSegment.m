function [inside,tOutside] = meshContainsSegment(mesh,p0,p1,tol)
% MESHCONTAINSSEGMENT Is every point of a segment in the closed cavity?
% mesh is the oriented, watertight surface from prepareTankMesh.
% Boundary contact, including coplanar segments, is permitted.
% tOutside is a witness parameter in [0,1] if false, NaN otherwise.
% tol: absolute boundary tolerance in metres; default 64 ulps of
% the cavity coordinate scale. At tol>0, the boundary band is the
% intersection of the five expanded face half-spaces per triangle.
% This is a geometric test, not sampling on a fixed grid.
validateattributes(p0,{'numeric'},{'real','finite','numel',3});
validateattributes(p1,{'numeric'},{'real','finite','numel',3});
p0=double(p0(:).'); p1=double(p1(:).');
if nargin<4 || isempty(tol)
    tol=64*eps(max([mesh.scale;abs(mesh.anchor(:))]));
else
    validateattributes(tol,{'numeric'},{'real','finite','scalar','nonnegative'});
    tol=double(tol);
end
% Quick rejection prevents arithmetic with distant, extreme coordinates.
mn=min(mesh.P,[],1); mx=max(mesh.P,[],1);
inside=false; tOutside=NaN;
if any(p0<mn-tol | p0>mx+tol), tOutside=0; return; end
if any(p1<mn-tol | p1>mx+tol), tOutside=1; return; end
% Center and scale before evaluating distances and solid angles.
Q=mesh.Q/mesh.scale;
p0=(p0-mesh.anchor)/mesh.scale;
p1=(p1-mesh.anchor)/mesh.scale;
tol=tol/mesh.scale;
T=mesh.T;
a=Q(T(:,1),:); b=Q(T(:,2),:); c=Q(T(:,3),:);
N=unitRows(cross(b-a,c-a,2));
E1=unitRows(cross(N,b-a,2));
E2=unitRows(cross(N,c-b,2));
E3=unitRows(cross(N,a-c,2));
% Intersect the segment with the tolerance prism of every triangle.
% At zero tolerance this is the triangle itself, including all edges.
% Each intersection is empty, a point, or a closed parameter interval.
d0=sum(bsxfun(@minus,p0,a).*N,2);
d1=sum(bsxfun(@minus,p1,a).*N,2);
F0=[tol+d0,tol-d0, ...
    tol+sum(bsxfun(@minus,p0,a).*E1,2), ...
    tol+sum(bsxfun(@minus,p0,b).*E2,2), ...
    tol+sum(bsxfun(@minus,p0,c).*E3,2)];
F1=[tol+d1,tol-d1, ...
    tol+sum(bsxfun(@minus,p1,a).*E1,2), ...
    tol+sum(bsxfun(@minus,p1,b).*E2,2), ...
    tol+sum(bsxfun(@minus,p1,c).*E3,2)];
lo=zeros(size(T,1),1); hi=ones(size(T,1),1); valid=true(size(lo));
for k=1:5
    x=F0(:,k); y=F1(:,k);
    valid=valid & ~(x<0 & y<0);
    enter=x<0 & y>=0; leave=x>=0 & y<0;
    lo(enter)=max(lo(enter),x(enter)./(x(enter)-y(enter)));
    hi(leave)=min(hi(leave),x(leave)./(x(leave)-y(leave)));
end
valid=valid & lo<=hi;
bands=sortrows([lo(valid),hi(valid)],1);
% Between boundary intervals the segment cannot meet a wall.
% Its inside/outside status is constant on each such open interval.
% A single solid-angle evaluation per gap is therefore sufficient.
right=0;
for k=1:size(bands,1)
    if bands(k,1)>right
        [ok,t]=checkGap(right,bands(k,1),p0,p1,a,b,c);
        if ~ok, tOutside=t; return; end
    end
    right=max(right,bands(k,2));
    if right>=1, break; end
end
if right<1
    [ok,t]=checkGap(right,1,p0,p1,a,b,c);
    if ~ok, tOutside=t; return; end
end
inside=true;
end

function U=unitRows(X)
L=sqrt(sum(X.^2,2));
if any(L<=0 | ~isfinite(L))
    error('meshContainsSegment:Degenerate','Cannot normalize a triangle or edge.');
end
U=bsxfun(@rdivide,X,L);
end

function [inside,t]=checkGap(lo,hi,p0,p1,a,b,c)
t=lo+(hi-lo)/2;
if t<=lo || t>=hi
    error('meshContainsSegment:Resolution','Cannot resolve a boundary gap in floating point.');
end
p=(1-t)*p0+t*p1;
u=unitRows(bsxfun(@minus,a,p));
v=unitRows(bsxfun(@minus,b,p));
w=unitRows(bsxfun(@minus,c,p));
num=sum(u.*cross(v,w,2),2);
den=1+sum(u.*v,2)+sum(v.*w,2)+sum(w.*u,2);
winding=sum(2*atan2(num,den))/(4*pi);
% Outward shells contribute +1 inside; reversed inner shells subtract 1.
% Do not silently guess when numerical precision or topology is ambiguous.
if abs(winding-1)<1e-5
    inside=true;
elseif abs(winding)<1e-5
    inside=false;
else
    error('meshContainsSegment:Winding','Ambiguous cavity winding number %.17g at t=%.17g.',winding,t);
end
end
