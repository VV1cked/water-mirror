function test_calibrationGeometry
% The contour-free calibration path must retain the direct geometry results.
mesh=steppedTankMesh;
normals=[0 0 1;0 1 0;1 2 -3;-2 -1 3];
for i=1:size(normals,1)
    n=normals(i,:).'; n=n/norm(n);
    levels=mesh.Q*n+mesh.anchor*n;
    hh=linspace(min(levels),max(levels),9);
    for h=hh
        [~,a,v,~,g]=meshGeometry(mesh,n,h,'both');
        [c,aa,vv,segments,gg]=meshGeometry(mesh,n,h,'moments');
        assert(isequaln(a,aa)&&isequaln(v,vv)&&isequaln(g,gg));
        assert(isempty(segments)&&all(isnan(c)));
    end
end
% Cancellation is still checked for each level, including after a completed
% direction; precomputed readouts must not commit an unfinished direction.
xyz=[.5 .4 .1 .5 .4 .8];
r=calibrateTankDirections(mesh,xyz,1,[0 0 -1;0 0 1],9,@(done,total)done<1.2);
assert(r.cancelled&&r.completedPairs==1&&numel(r.curves)==1);
disp('Calibration moment path and cancellation tests passed.');
end
