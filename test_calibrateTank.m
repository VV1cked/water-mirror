function test_calibrateTank
% Independent unit cube: horizontal V=h, sensor span [.25,.75].
P=[0 0 0;1 0 0;1 1 0;0 1 0;0 0 1;1 0 1;1 1 1;0 1 1];
F=[1 4 3 2;5 6 7 8;1 2 6 5;2 3 7 6;3 4 8 7;4 1 5 8];
T=[F(:,[1 2 3]);F(:,[1 3 4])]; mesh=prepareTankMesh(P,T);
xyz=[.5 .5 .25 .5 .5 .75;.2 .5 .5 .8 .5 .5];
r=calibrateTank(mesh,xyz,[1;2],0,0,5);
c=r.curves(1);
assert(r.completedPairs==1 && ~r.cancelled);
assert(max(abs(c.volume-c.h))<1e-12);
assert(max(abs(c.wetFraction(:,1)-[0;0;.5;1;1]))<1e-12);
assert(isequal(c.wetFraction(:,2),[0;0;1;1;1]));
assert(abs(c.sensitivity(3,1)-1)<1e-12 && isnan(c.sensitivity(3,2)));
assert(isnan(c.sensitivity(2,1)) && isnan(c.sensitivity(4,1)));
assert(all(isnan(c.area([1 end]))));
assert(all(all(c.sensitivityState([1 end],:)==1)));
assert(c.sensitivityState(3,1)==0 && c.sensitivityState(3,2)==3);
assert(c.sensitivityState(2,1)==3 && c.sensitivityState(4,1)==3);
[columns,data]=calibrationTableData(c,r.capacity,r.sensorIDs);
assert(numel(columns)==11 && isequal(size(data),[5 11]));
assert(strcmp(data{1,4},'N/A: empty/full'));
assert(strcmp(data{3,11},'N/A: sensor transition'));
assert(abs(data{3,8}-1)<1e-12 && data{2,11}==0);
assert(all(cellfun(@(x)ischar(x)||(isnumeric(x)&&isfinite(x)),data(:))));
% Nonlinear geometry: slanted cube, verify all samples against direct
% volume and sensor routines and check the sensor endpoints are present.
r=calibrateTank(mesh,xyz,[1;2],[-20 0 20],[-15 15],9);
assert(r.completedPairs==6);
for i=1:numel(r.curves)
 c=r.curves(i); assert(all(diff(c.volume)>=0));
 assert(all(isfinite(c.h)) && all(isfinite(c.volume)));
 assert(all(isfinite(c.wetLength(:))) && all(isfinite(c.wetFraction(:))));
 assert(isequal(isnan(c.sensitivity),c.sensitivityState~=0));
 assert(c.volume(1)==0 && c.volume(end)==mesh.capacity);
 assert(all(c.wetFraction(1,:)==0) && all(c.wetFraction(end,:)==1));
 assert(all(ismember(xyz(:,1:3)*c.n,c.h)) && all(ismember(xyz(:,4:6)*c.n,c.h)));
 for j=2:numel(c.h)-1
  assert(abs(meshVolume(mesh,c.n,c.h(j))-c.volume(j))<1e-12);
  for k=1:2
   p=mirrorSegment(mesh,c.n,c.h(j),xyz(k,1:3),xyz(k,4:6));
   assert(abs(p.wetLength-c.wetLength(j,k))<1e-12);
  end
 end
end
% Cancel after one complete orientation; no half-curve is exported.
p=calibrateTank(mesh,xyz,[1;2],[0 20],0,5,@(done,total)done<1.2);
assert(p.cancelled && p.completedPairs==1 && numel(p.curves)==1);
name=[tempname '.csv']; cleanup=onCleanup(@()delete(name)); %#ok<NASGU>
exportTankCalibrationCSV(p,name); raw=fileread(name);
assert(numel(strfind(raw,sprintf('\n')))==1+numel(p.curves(1).h)*2);
assert(isempty(strfind(raw,'NaN')) && isempty(strfind(raw,'Inf')));
assert(~isempty(strfind(raw,'area_status,sensitivity_status')));
assert(~isempty(strfind(raw,'N/A: empty/full,N/A: empty/full')));
assert(~isempty(strfind(raw,'N/A: sensor transition')));
% A true zero-area interval between two disconnected cavities is not a
% regular inverse V->h branch, even though its sensor readings are finite.
separate=prepareTankMesh([P;bsxfun(@plus,P,[0 0 2])],[T;T+8]);
z=calibrateTank(separate,xyz(1,:),1,0,0,7); q=z.curves(1);
mid=find(abs(q.h-1.5)<1e-12,1);
assert(~isempty(mid) && q.area(mid)==0 && q.sensitivityState(mid,1)==2);
assert(isnan(q.sensitivity(mid,1)) && q.wetFraction(mid,1)==1);
[~,d]=calibrationTableData(q,z.capacity,z.sensorIDs);
assert(strcmp(d{mid,8},'N/A: zero area'));
failed=false;
try, calibrateTank(mesh,[xyz;2 2 2 3 3 3],[1;2;3],0,0,5); catch err
 failed=strcmp(err.identifier,'calibrateTank:InvalidSensor');
end
assert(failed);
disp('Tank calibration tests passed.');
end
