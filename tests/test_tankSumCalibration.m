function test_tankSumCalibration
P=[0 0 0;1 0 0;1 1 0;0 1 0;0 0 1;1 0 1;1 1 1;0 1 1];
F=[1 4 3 2;5 6 7 8;1 2 6 5;2 3 7 6;3 4 8 7;4 1 5 8];
mesh=prepareTankMesh(P,[F(:,[1 2 3]);F(:,[1 3 4])]);
xyz=[.5 .5 .1 .5 .5 .9;.2 .5 .4 .2 .5 .6];
cal=calibrateTankDirections(mesh,xyz,[1;2],[0 0 -1;0 0 1],5);
L=tankSensorLengths(cal); c=cal.curves(1); c.valid=true(size(c.volume));
[z,names]=tankCalibrationPlotValues(c,1,[1;2],1,L);
assert(strcmp(names{end},'Total')&&all(abs(z(:,3)-100*sum(c.wetLength,2)/sum(L))<1e-12));
j=find(abs(c.volume-.25)<1e-12,1);
assert(abs(z(j,3)-15)<1e-10&&abs(z(j,3)-mean(z(j,1:2)))>1);
sensors=prepareTankSensors(mesh,xyz);
q=tankSumCalibration(mesh,sensors,[0;0;1],c.h);
[b,closed]=tankInvertSum(q,50); assert(max(abs(b-.5))<1e-12&&all(closed));
[b,closed]=tankInvertSum(q,0); assert(max(abs(b-[0 .1]))<1e-12&&all(closed));
% Parallel sensor gives a true step, not a fictitious inverse ramp.
horizontal=prepareTankSensors(mesh,[.2 .5 .5 .8 .5 .5]);
q=tankSumCalibration(mesh,horizontal,[0;0;1]);
[b,closed]=tankInvertSum(q,0); assert(max(abs(b-[0 .5]))<1e-12&&closed(1)&&~closed(2));
[b,closed]=tankInvertSum(q,100); assert(max(abs(b-[.5 1]))<1e-12&&all(closed));
assert(all(isnan(tankInvertSum(q,50))));
T=tankSumSegments(q); assert(numel(T.SignalStart_pct)==5&&all(T.SignalStart_pct==T.SignalEnd_pct));
% Full-domain functions accept all 3 coordinates with both signs.
opt=struct('ranges',[-1 1 1;-1 1 1;-1 1 1]);
fn=tankWorkspaceCharacteristic(cal,1,0,'Full domain','Function',opt);
assert(max(abs(fn(.25,0,0,-1)-[18.75 0 15]))<1e-8);
assert(max(abs(fn(.25,0,0,1)-[18.75 0 15]))<1e-8);
assert(numel(fn(.5,1,0,0))==3);
for method={'Exact','Linear','PCHIP','Nearest'}
 opt.method=method{1};
 fn=tankWorkspaceCharacteristic(cal,17,0,'Full domain','Function',opt);
 [b,closed]=fn(50,0,0,-1);
 assert(max(abs(b-.5))<1e-8&&all(closed));
end
T=tankWorkspaceCharacteristic(cal,1,0,'Full domain','Table',opt);
assert((isstruct(T)||istable(T))&&numel(T.V_m3)==cal.sampleCount&&all(ismember({'V_m3','Ix','Iy','Iz'},T.Properties.VariableNames)));
T=tankWorkspaceCharacteristic(cal,17,0,'Full domain','Table',opt);
assert((isstruct(T)||istable(T))&&all(ismember({'StartIncluded','EndIncluded'},T.Properties.VariableNames)));
% Every export branch must preserve its named columns on either runtime,
% including diagnostics, mass properties, blind intervals and influence.
for metric=[2:14 16 18:20]
 T=tankWorkspaceCharacteristic(cal,metric,0,'Full domain','Table',opt);
 names=T.Properties.VariableNames;
 if metric==19
  assert(all(ismember({'Min_pct','Max_pct','ValidDirections'},names)));
 else
  assert(all(ismember({'Ix','Iy','Iz'},names)));
 end
 count=size(T.(names{1}),1);
 for column=1:numel(names), assert(size(T.(names{column}),1)==count); end
end
% Default names use the actual sensor ID, not its position in the list.
ids=[7;42];
assert(strcmp(tankWorkspaceName(1,0,ids,'Full domain','Function'),'sensorResponse'));
assert(strcmp(tankWorkspaceName(1,2,ids,'Full domain','Function'),'sensorResponse_S42'));
assert(strcmp(tankWorkspaceName(1,3,ids,'Current slice','Table'),'totalResponseSliceTable'));
assert(strcmp(tankWorkspaceName(17,0,ids,'Full domain','Table'),'calibrationCurveTable'));
assert(strcmp(tankWorkspaceName(19,3,ids,'Full domain','Function'),'responseEnvelope_Total'));
assert(strcmp(tankWorkspaceName(12,2,ids,'Current slice','Function'),'massCenterDisplacement_YSlice'));
% Every visible characteristic and format/scope combination produces a valid name.
for m=[1:14 16:20]
    components=0;
    if any(m==[1 16 19 20]), components=0:3;
    elseif any(m==[2 4 6 7]), components=0:2;
    elseif any(m==[8 12]), components=0:3; end
    for k=components
        for scope={'Full domain','Current slice'}
            for format={'Function','Table'}
                assert(isvarname(tankWorkspaceName(m,k,ids,scope{1},format{1})));
            end
        end
    end
end
disp('Summed signal and Workspace export tests passed.');
end
