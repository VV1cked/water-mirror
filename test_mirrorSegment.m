function test_mirrorSegment
n=[0;0;1]; h=.5;
r=planeSegment(n,h,[0 0 0],[3 0 4]);
assert(strcmp(r.status,'crossing') && abs(r.t-.125)<1e-14);
assert(norm(r.point-[.375;0;.5])<1e-14);
assert(r.length==5 && abs(r.wetLength-.625)<1e-14);
assert(abs(r.distanceFromStart-.625)<1e-14 && abs(r.dryLength-4.375)<1e-14);
assert(isequal(r.depths,[.5;-3.5]) && isequal(r.endpointSide,[-1;1]));
q=planeSegment(n,h,[3 0 4],[0 0 0]);
assert(norm(q.point-r.point)<1e-14 && abs(q.t+r.t-1)<1e-14);
assert(abs(q.wetLength-r.wetLength)<1e-14);
% Parallel, entirely below or above.
r=planeSegment(n,h,[0 0 0],[1 0 0]);
assert(strcmp(r.status,'below') && isnan(r.t) && r.wetFraction==1);
r=planeSegment(n,h,[0 0 1],[1 0 1]);
assert(strcmp(r.status,'above') && isnan(r.t) && r.wetLength==0 && all(isnan(r.wetInterval)));
% Nonparallel segment with line intersection outside its endpoints.
r=planeSegment(n,h,[0 0 1],[0 0 2]);
assert(strcmp(r.status,'above') && isnan(r.t));
% Endpoint contact from either side and either direction.
for z=[0 1]
 r=planeSegment(n,h,[0 0 h],[0 0 z]);
 q=planeSegment(n,h,[0 0 z],[0 0 h]);
 assert(strcmp(r.status,'touching') && strcmp(q.status,'touching'));
 assert(r.t==0 && q.t==1 && norm(r.point-q.point)==0);
 assert(r.wetFraction==double(z<h) && q.wetFraction==r.wetFraction);
end
r=planeSegment(n,h,[0 0 h],[1 0 h]);
assert(strcmp(r.status,'coplanar') && isnan(r.t) && r.wetLength==1);
r=planeSegment(n,h,[0 0 h],[0 0 h]);
assert(strcmp(r.status,'touching') && r.t==0 && r.length==0 && isnan(r.wetFraction));
r=planeSegment(n,h,[0 0 0],[0 0 0]);
assert(strcmp(r.status,'below') && r.length==0 && isnan(r.wetFraction));
% Explicit tolerance, unsnapped distances preserved.
r=planeSegment(n,h,[0 0 h+1e-8],[0 0 1],1e-7);
assert(strcmp(r.status,'touching') && r.signedDistances(1)>0 && r.endpointSide(1)==0);
r=planeSegment(n,h,[0 0 h+1e-8],[0 0 1],0);
assert(strcmp(r.status,'above'));
% Tilted plane; verify both geometric constraints.
n=[1;2;3]/sqrt(14); p0=[0;0;0]; p1=[1;1;1]; h=.7;
r=planeSegment(n,h,p0,p1);
assert(strcmp(r.status,'crossing') && abs(n.'*r.point-h)<1e-14);
assert(norm(r.point-p0-r.t*(p1-p0))<1e-14);
% Interchange wet/dry by reversing the normal.
q=planeSegment(-n,-h,p0,p1);
assert(abs(q.wetLength+r.wetLength-r.length)<1e-14 && norm(q.point-r.point)<1e-14);
% Integration with the tank solver (horizontal and tilted).
mesh=steppedTankMesh;
for n=[[0;0;1],[1;2;3]/sqrt(14)]
 sol=meshLevel(mesh,n,.4*mesh.capacity); assert(sol.converged);
 p0=[.5;.4;0]; p1=[.5;.4;.9];
 r=mirrorSegment(mesh,n,sol.h,p0,p1);
 assert(strcmp(r.status,'crossing') && abs(n.'*r.point-sol.h)<1e-12);
end
failed=false; try, planeSegment([0 0 2],.5,p0,p1); catch err
 failed=strcmp(err.identifier,'mirrorSegment:Normal');
end
assert(failed);
test_meshContainsSegment;
disp('mirrorSegment tests passed.');
end
