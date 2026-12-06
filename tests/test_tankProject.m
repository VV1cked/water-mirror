function test_tankProject
% Data-level round trip, including stale/partial calibration and drafts.
m=steppedTankMesh;
xyz=[.5 .4 .1 .5 .4 .8]; ids=4;
cal=calibrateTank(m,xyz,ids,[0 15],0,5,@(done,total)done<1.2);
assert(cal.cancelled && cal.completedPairs==1);
settings=struct('ranges',[0 15 15;0 0 1],'levelsText','5','metric',7, ...
    'pair',1,'result',cal,'stale',false);
project=struct('format','water-mirror-project','version',1,'vertices',m.P, ...
    'faces',m.T,'sensorXYZ',xyz,'sensorIDs',ids,'nextSensorID',10, ...
    'anglesDeg',[12;-8],'attitudeAxes',[1;2],'volume',.4*m.capacity,'solver',3,'driftHistory',0, ...
    'showSensors',1,'history',2,'selectedTab',4,'viewAngles',[30 20],'displayUnits',4, ...
    'calibration',settings);
name=[tempname '.mat']; cleanup=onCleanup(@()remove(name)); %#ok<NASGU>
saveTankProject(name,project);
[p,q,s]=loadTankProject(name);
assert(isequaln(project,p)&&isequal(m.P,q.P)&&isequal(m.T,q.T)&&s.valid);
assert(~tankProjectChanged(project,p));
% A validated/loaded public calibrateTank snapshot remains v4, and must be
% usable directly by the same APIs as the UI's migrated directional snapshot.
loadedInfluence=tankResponseInfluence(p.calibration.result,1);
assert(size(loadedInfluence.response,2)==cal.completedPairs);
for metric=[16 19 20]
    T=tankWorkspaceCharacteristic(p.calibration.result,metric,0,'Full domain','Table');
    assert(~isempty(T.V_m3));
end
viewOnly=p; viewOnly.selectedTab=2; viewOnly.calibration.metric=14; viewOnly.displayUnits=1;
viewOnly.calibration.plotAxes=6; viewOnly.calibration.plotComponent=2; viewOnly.calibration.fixedFillText='37';
assert(~tankProjectChanged(project,viewOnly));
allSeries=viewOnly; allSeries.calibration.plotComponent=0;
assert(~tankProjectChanged(project,allSeries));
allPrefs=validateTankProject(allSeries); assert(allPrefs.calibration.plotComponent==0);
prefs=validateTankProject(viewOnly); assert(prefs.calibration.plotAxes==6 && strcmp(prefs.calibration.fixedFillText,'37'));
changed=p; changed.volume=.5*m.capacity; assert(tankProjectChanged(project,changed));
% Attitude is project content, not a view preference.
changed=project; changed.attitudeAxes=[2;3];
p=validateTankProject(changed); assert(p.calibration.stale);
assert(tankProjectChanged(project,p));
% Round-trip nondefault axes and unrestricted finite angles, with a matching snapshot.
wide=project; wide.attitudeAxes=[-2;3]; wide.anglesDeg=[240;-135];
wide.calibration.ranges=[120 240 120;-135 -135 1];
wide.calibration.result=calibrateTank(m,xyz,ids,[120 240],-135,5,[],wide.attitudeAxes);
saveTankProject(name,wide); p=loadTankProject(name);
assert(isequaln(p,wide)&&~p.calibration.stale);
assert(isequal(p.calibration.result.attitudeAxes,wide.attitudeAxes));
bad=wide; bad.attitudeAxes=[1;-1]; failed=false;
try, validateTankProject(bad); catch, failed=true; end
assert(failed);
p=project;
changed=p; changed.calibration.levelsText='7'; assert(tankProjectChanged(project,changed));
changed=p; changed.calibration.result=[]; assert(tankProjectChanged(project,changed));
assert(tankProjectChanged([],p));
% Old version-3 calibration projects are upgraded without rerunning sensor calibration.
old=rmfield(project,{'displayUnits','attitudeAxes'}); old.calibration.result.version=3;
old.calibration.result=rmfield(old.calibration.result,'attitudeAxes');
old.calibration.result.curves=rmfield(old.calibration.result.curves,'massCenter');
p=validateTankProject(old);
assert(p.calibration.result.version==4 && p.displayUnits==1);
assert(isequal(p.attitudeAxes,[1;2])&&isequal(p.calibration.result.attitudeAxes,[1;2]));
assert(isequaln(p.calibration.result.curves(1).massCenter,cal.curves(1).massCenter) || ...
    max(max(abs(p.calibration.result.curves(1).massCenter(2:end,:)-cal.curves(1).massCenter(2:end,:))))<1e-12);
% Save incomplete sensor drafts and preserve a stale calibration snapshot.
project.sensorXYZ=[xyz;NaN 0 0 0 0 1];
project.sensorIDs=[4;9];
saveTankProject(name,project);
[p,~,s]=loadTankProject(name);
assert(p.calibration.stale && isequaln(p.calibration.result,cal));
assert(s(1).valid && ~s(2).valid && strcmp(s(2).status,'incomplete'));
% Empty configuration with no calibration.
project.sensorXYZ=zeros(0,6); project.sensorIDs=zeros(0,1);
project.calibration.result=[]; project.calibration.pair=1; project.calibration.stale=false;
saveTankProject(name,project);
[p,~,s]=loadTankProject(name);
assert(isempty(s)&&isempty(p.calibration.result)&&p.nextSensorID==10);
% Reject invalid metadata without replacing the existing valid file.
bad=project; bad.volume=2*m.capacity; failed=false;
try, saveTankProject(name,bad); catch, failed=true; end
assert(failed); p=loadTankProject(name); assert(p.volume==project.volume);
bad=project; bad.version=99; failed=false;
try, validateTankProject(bad); catch, failed=true; end
assert(failed);
bad=project; bad.calibration.result=cal; bad.calibration.result.curves(1).wetLength(1)=NaN;
failed=false; try, validateTankProject(bad); catch, failed=true; end
assert(failed);
disp('Tank project round-trip tests passed.');
end
function remove(filename)
if exist(filename,'file')==2, delete(filename); end
end
