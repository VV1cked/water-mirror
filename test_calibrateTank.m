function test_calibrateTank
% Independent unit cube: V=h horizontally, sensor span [.25,.75].
P=[0 0 0;1 0 0;1 1 0;0 1 0;0 0 1;1 0 1;1 1 1;0 1 1];
F=[1 4 3 2;5 6 7 8;1 2 6 5;2 3 7 6;3 4 8 7;4 1 5 8];
T=[F(:,[1 2 3]);F(:,[1 3 4])]; mesh=prepareTankMesh(P,T);
xyz=[.5 .5 .25 .5 .5 .75;.2 .5 .5 .8 .5 .5];
r=calibrateTank(mesh,xyz,[1;2],0,0,5); c=r.curves(1);
assert(r.completedPairs==1 && ~r.cancelled && r.version==4);
assert(max(abs(c.volume-c.h))<1e-12);
assert(max(abs(c.wetFraction(:,1)-[0;0;.5;1;1]))<1e-12);
assert(isequal(c.wetFraction(:,2),[0;0;1;1;1]));
assert(isequal(c.area([1 end]),[0;0]));
assert(max(abs(c.sensitivity(:,1)-[0;1;1;0;0]))<1e-12);
assert(max(abs(c.sensitivityLeft(2:end,1)-[0;1;1;0]))<1e-12);
assert(isinf(c.sensitivityLeft(3,2)) && c.sensitivityLeft(3,2)>0);
assert(c.sensitivityRight(3,2)==0);
assert(all(isnan(c.sensitivityLeft(1,:))) && all(isnan(c.sensitivityRight(end,:))));
[columns,data]=calibrationTableData(c,r.capacity,r.sensorIDs);
assert(numel(columns)==18 && isequal(size(data),[5 18]));
assert(data{1,4}==0 && data{end,4}==0);
assert(strcmp(data{3,14},'+Inf (limit)'));
assert(strcmp(data{1,9},'N/A: outside V range'));
assert(abs(data{3,8}-1)<1e-12);
assert(all(isnan(c.massCenter(1,:))));
expected=[repmat([.5 .5],4,1),c.h(2:end)/2];
assert(max(max(abs(c.massCenter(2:end,:)-expected)))<1e-12);
assert(strcmp(data{1,16},'N/A: empty') && abs(data{3,18}-.25)<1e-12);
% A vertical sensor spanning the whole cube: geometric area limit=1
% even when the displayed mirror area is zero.
z=calibrateTank(mesh,[.5 .5 0 .5 .5 1],1,0,0,3); q=z.curves(1);
assert(all(q.area([1 end])==0) && max(abs(q.sensitivity-1))<1e-12);
% Parallel sensors on the bottom/top produce genuine one-sided jumps.
z=calibrateTank(mesh,[.2 .5 0 .8 .5 0;.2 .5 1 .8 .5 1],[1;2],0,0,3);
q=z.curves(1); assert(isinf(q.sensitivityRight(1,1)) && q.sensitivityRight(1,1)>0);
assert(isinf(q.sensitivityLeft(end,2)) && q.sensitivityLeft(end,2)>0);
% Two disconnected cubes, plateau V=1: nearest varying volume branch.
separate=prepareTankMesh([P;bsxfun(@plus,P,[0 0 2])],[T;T+8]);
z=calibrateTank(separate,xyz(1,:),1,0,0,7); q=z.curves(1);
mid=find(abs(q.h-1.5)<1e-12,1);
assert(~isempty(mid) && q.area(mid)==0 && q.sensitivity(mid)==0);
assert(q.sensitivityLeft(mid)==0 && q.sensitivityRight(mid)==0);
% A sensor through the lowest vertex of a tilted cube: area tends to
% zero, nonzero slope gives a positive infinite sensitivity.
z=calibrateTank(mesh,[0 0 0 0 0 1],1,20,-20,9);
q=z.curves(1);
% lowest vertex is (0,0,0) for this orientation.
assert(q.area(1)==0 && isinf(q.sensitivity(1)) && q.sensitivity(1)>0);
% Nonlinear geometry: slanted cube, verify all samples against direct
% volume and sensor routines and check sensor endpoints are present.
r=calibrateTank(mesh,xyz,[1;2],[-20 0 20],[-15 15],9);
assert(r.completedPairs==6);
for i=1:numel(r.curves)
 c=r.curves(i); assert(all(diff(c.volume)>=0));
 assert(all(isfinite(c.h)) && all(isfinite(c.volume)) && all(isfinite(c.area)));
 assert(all(isfinite(c.wetLength(:))) && all(isfinite(c.wetFraction(:))));
 assert(~any(isnan(c.sensitivity(:))));
 assert(c.volume(1)==0 && c.volume(end)==mesh.capacity);
 assert(all(c.wetFraction(1,:)==0) && all(c.wetFraction(end,:)==1));
 assert(all(ismember(xyz(:,1:3)*c.n,c.h)) && all(ismember(xyz(:,4:6)*c.n,c.h)));
 for j=2:numel(c.h)-1
  assert(abs(meshVolume(mesh,c.n,c.h(j))-c.volume(j))<1e-12);
  g=meshMassCenter(mesh,c.n,c.h(j));
  if c.volume(j)>0, assert(norm(g-c.massCenter(j,:).')<1e-12); end
  for k=1:2
   p=mirrorSegment(mesh,c.n,c.h(j),xyz(k,1:3),xyz(k,4:6));
   assert(abs(p.wetLength-c.wetLength(j,k))<1e-12);
  end
 end
end
p=calibrateTank(mesh,xyz,[1;2],[0 20],0,5,@(done,total)done<1.2);
assert(p.cancelled && p.completedPairs==1 && numel(p.curves)==1);
name=[tempname '.csv']; cleanup=onCleanup(@()delete(name)); %#ok<NASGU>
exportTankCalibrationCSV(p,name); raw=fileread(name);
assert(numel(strfind(raw,sprintf('\n')))==1+numel(p.curves(1).h)*2);
assert(isempty(strfind(raw,'NaN')));
assert(~isempty(strfind(raw,'dL_dV_left,dL_dV_right')));
assert(~isempty(strfind(raw,'no free surface,right limit')));
assert(~isempty(strfind(raw,'Inf')));
failed=false;
try, calibrateTank(mesh,[xyz;2 2 2 3 3 3],[1;2;3],0,0,5); catch err
 failed=strcmp(err.identifier,'calibrateTank:InvalidSensor');
end
assert(failed);
disp('Tank calibration tests passed.');
end
