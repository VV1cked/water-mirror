function test_calibrationSensorReadings
% Numeric batches must preserve the public readout's contact and step laws.
base=[.5 .4 .1 .5 .4 .8;.6 .4 .8 .6 .4 .1; ...
      .2 .3 .5 .8 .3 .5;.2 .3 .5 .8 .3 .5+eps;.2 .2 .2 .8 .7 .8];
normals=[0 0 1;1 0 0;1 2 -3;eps 0 1];
for shift=[0 1e6]
    xyz=base+shift;
    sensors=repmat(struct('p0',[],'p1',[],'length',0,'valid',true),size(xyz,1),1);
    for k=1:numel(sensors)
        sensors(k).p0=xyz(k,1:3).'; sensors(k).p1=xyz(k,4:6).';
        sensors(k).length=norm(sensors(k).p1-sensors(k).p0);
    end
    for d=1:size(normals,1)
        n=normals(d,:).'; n=n/norm(n);
        ends=[xyz(:,1:3)*n;xyz(:,4:6)*n];
        tol=16*eps(max(abs(xyz(:))));
        hh=unique([min(ends)-1;ends;ends-tol/2;ends+tol/2; ...
                   ends-2*tol;ends+2*tol;max(ends)+1]);
        [wet,fraction]=calibrationSensorReadings(sensors,n,hh);
        assert(isequal(size(wet),[numel(hh),numel(sensors)]));
        for j=1:numel(hh)
            state='plane'; if j==1, state='empty'; elseif j==numel(hh), state='full'; end
            r=readTankSensors(sensors,n,hh(j),state);
            assert(max(abs(wet(j,:)-[r.wetLength]))<2e-15);
            assert(max(abs(fraction(j,:)-[r.wetFraction]))<2e-15);
        end
    end
end
disp('Batched calibration readout equivalence tests passed.');
end
