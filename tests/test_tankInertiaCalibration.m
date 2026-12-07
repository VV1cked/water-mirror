function test_tankInertiaCalibration
% Signed direction and angle reference invariance on a unit cube.
D=tankInertiaGrid([-1 1 .5;-1 1 .5;-1 1 .5]);
assert(all(abs(sum(D.^2,2)-1)<1e-12));
assert(size(unique(round(D*1e13),'rows'),1)==size(D,1));
assert(all(ismember([eye(3);-eye(3)],D,'rows')));
failed=false; try, tankInertiaDirections([0 0 0]); catch, failed=true; end; assert(failed);
% Euler input is a parameterization of the same unit directions.
ar=[-30 30 30;-20 20 20;0 360 15];
A=tankInertiaAngleGrid(ar,[1;2]); assert(size(A,1)==9);
ar(3,:)=[-90 -10 17];
assert(isequal(A,tankInertiaAngleGrid(ar,[1;2]))); % yaw invariance
assert(isequal(tankInertiaAngleGrid([0 360 360;0 0 1;0 360 1]),[0 0 -1]));
C=tankInertiaAngleGrid([0 0 1;90 90 1;0 90 15],[-2;3]);
B=tankAttitudeFrame([-2;3]); assert(norm(C-B(:,1).')<1e-12);
name=tankInertiaDirectionLabel([0 0 -1],[1;2]);
assert(~isempty(strfind(name,'R+0.00 P+0.00 Y0'))&&~isempty(strfind(name,'-1.0000'))); %#ok<STREMP>

for j=1:size(D,1)
    angles=tankInertiaAngles(D(j,:),[-2;3]);
    n=tankAttitudeNormal(tankAttitudeRadians(angles),B);
    assert(norm(n+D(j,:).')<1e-12);
end
P=[0 0 0;1 0 0;1 1 0;0 1 0;0 0 1;1 0 1;1 1 1;0 1 1];
F=[1 4 3 2;5 6 7 8;1 2 6 5;2 3 7 6;3 4 8 7;4 1 5 8];
T=[F(:,[1 2 3]);F(:,[1 3 4])]; mesh=prepareTankMesh(P,T);
xyz=[.5 .5 .1 .5 .5 .9]; ids=1;
cal=calibrateTankDirections(mesh,xyz,ids,[0 0 -2;0 0 1;0 0 -1],5);
assert(cal.version==5&&cal.completedPairs==2);
for j=1:2
 c=cal.curves(j); assert(isequal(c.n,-c.inertia));
 k=find(abs(c.volume-.5)<1e-12,1);
 expected=[.5 .5 .5+.25*c.inertia(3)];
 assert(norm(c.massCenter(k,:)-expected)<1e-12);
 assert(abs(c.area(k)-1)<1e-12);
end
changed=tankReframeCalibration(cal,[-2;3]);
for j=1:2
 assert(isequal(changed.curves(j).n,cal.curves(j).n));
 assert(isequaln(changed.curves(j).wetLength,cal.curves(j).wetLength));
end
% Grid slices have one unique direction per coordinate in each hemisphere.
D=tankInertiaGrid([-1 1 1;-1 1 1;-1 1 1]);
cal=calibrateTankDirections(mesh,xyz,ids,D,5);
[~,pair]=min(sum(bsxfun(@minus,cal.directions,[0 0 -1]).^2,2));
for mode=2:10
 q=tankInertiaPlotGrid(cal,mode,pair,.5,-1);
 assert(all(q.valid(:)));
 assert(all(abs(sum(q.inertia.^2,2)-1)<1e-12));
 spec=tankInertiaPlotSpec(mode);
 assert(all(q.inertia(:,spec(4))<=1e-12));
 if spec(3)>0, assert(all(abs(q.inertia(:,spec(3))-cal.directions(pair,spec(3)))<1e-12)); end
 if mode<=4||mode>=8, assert(all(abs(q.volume(:)-.5)<1e-12)); end
end
% Save/load direction snapshot; changed attitude frame does not stale it.
s=struct('ranges',[-1 1 1;-1 1 1;-1 1 1],'levelsText','5','metric',1,'pair',pair,'result',cal,'stale',false);
p=struct('format','water-mirror-project','version',1,'vertices',mesh.P,'faces',mesh.T, ...
 'sensorXYZ',xyz,'sensorIDs',ids,'nextSensorID',2,'anglesDeg',[0;0],'attitudeAxes',[-2;3], ...
 'volume',.5,'solver',3,'driftHistory',0,'showSensors',1,'history',2,'selectedTab',3, ...
 'viewAngles',[30 20],'displayUnits',1,'calibration',s);
p=validateTankProject(p);
assert(~p.calibration.stale&&isequal(p.calibration.result.attitudeAxes,p.attitudeAxes));
assert(isequal(p.calibration.result.directions,cal.directions));
% Empty/full limit offsets, exact zero readout, and no fabricated centroid.
for j=1:cal.completedPairs
 c=cal.curves(j); n=c.n; proj=mesh.Q*n+mesh.anchor*n;
 empty=meshLevel(mesh,n,0); full=meshLevel(mesh,n,mesh.capacity);
 assert(empty.h==min(proj)&&full.h==max(proj)&&empty.area==0&&full.area==0);
 assert(empty.calls==0&&empty.converged&&all(isnan(empty.centroid)));
 h=meshLevelGrid(mesh,n,[0;mesh.capacity],c.h,c.volume);
 assert(isequal(h,[empty.h;full.h]));
 assert(all(all(c.wetFraction(c.volume==0,:)==0)));
 assert(all(all(c.wetLength(c.volume==0,:)==0)));
 assert(all(c.area(c.volume==0)==0)&&all(all(isnan(c.massCenter(c.volume==0,:)))));
 assert(all(all(~isnan(c.sensitivity(c.volume==0,:)))));
end
for mode=[2 3 4 8 9 10]
 q=tankInertiaPlotGrid(cal,mode,pair,0,-1);
 assert(all(q.valid(:))&&all(q.wetFraction(:)==0)&&all(q.wetLength(:)==0));
 assert(all(q.area==0)&&all(isfinite(q.h)));
 assert(all(~isnan(q.sensitivity(:))));
end
for method={'Exact','Nearest','Linear','PCHIP'}
 opt=struct('method',method{1});
 fn=tankWorkspaceCharacteristic(cal,1,0,'Full domain','Function',opt);
 assert(all(fn(0,0,0,-1)==0)&&all(fn(mesh.capacity,0,0,-1)==100));
 fn=tankWorkspaceCharacteristic(cal,3,0,'Full domain','Function',opt);
 assert(isfinite(fn(0,0,0,-1)));
end
p.calibration.rangeMode=2; p.calibration.angleRanges=ar;
p=validateTankProject(p);
assert(p.calibration.rangeMode==2&&isequal(p.calibration.angleRanges,ar));
% No arbitrary sample-count caps: exercise formerly rejected inputs without
% running a large calibration to completion.
dense=tankInertiaAngleGrid([0 21 .01;0 0 1;0 0 1]);
assert(size(dense,1)==2101);
cosines=tankInertiaGrid([-.5 .5 1/2048;0 0 1;-1 -.8 .2]);
assert(size(cosines,1)>=2049);
levels=2002;
partial=calibrateTankDirections(mesh,xyz,ids,dense,levels,@(~,~)false,p.attitudeAxes);
assert(partial.cancelled&&partial.completedPairs==0&&partial.nLevels==levels);
assert(partial.totalPairs==size(dense,1)&&partial.sampleCount==0);
legacyPartial=calibrateTank(mesh,xyz,ids,0:100,0,levels,@(~,~)false,p.attitudeAxes);
assert(legacyPartial.cancelled&&legacyPartial.nLevels==levels&&legacyPartial.totalPairs==101);
% Project persistence must accept a large requested grid, even when stopped
% before the first direction completes.
p.calibration.result=partial; p.calibration.pair=1;
filename=[tempname '.mat'];
cleanup=onCleanup(@()delete(filename)); %#ok<NASGU>
saveTankProject(filename,p);
loaded=loadTankProject(filename);
assert(loaded.calibration.result.totalPairs==2101&&loaded.calibration.result.nLevels==levels);
% Corrupt metadata must still be rejected.
bad=loaded; bad.calibration.result.sampleCount=1;
failed=false; try, validateTankProject(bad); catch, failed=true; end; assert(failed);
disp('Inertia direction calibration tests passed.');
end
