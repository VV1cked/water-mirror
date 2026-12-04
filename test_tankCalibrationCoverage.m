function test_tankCalibrationCoverage
% Unit cube analytic volume V=h, with event levels included.
r=struct('capacity',1,'sensorXYZ',[.5 .5 .2 .5 .5 .6; .6 .5 .4 .6 .5 .8]);
c=struct('alphaDeg',0,'betaDeg',0,'n',[0;0;1], ...
    'h',[0;.1;.2;.4;.6;.8;.9;1],'volume',[0;.1;.2;.4;.6;.8;.9;1]);
r.curves=c; q=tankCalibrationCoverage(r);
expected=[0 .2 0;.2 .4 1;.4 .6 2;.6 .8 1;.8 1 0];
assert(max(abs(q.intervals(:)-expected(:)))<1e-12);
assert(abs(q.blindPercent-40)<1e-12 && abs(q.largestBlindVolume-.2)<1e-12);
% A parallel sensor's jump does not create an observable volume interval.
r.sensorXYZ=[0 .5 .4 1 .5 .4]; q=tankCalibrationCoverage(r);
assert(isequal(q.intervals,[0 .4 0;.4 1 0]) && q.blindPercent==100);
assert(abs(q.largestBlindVolume-.6)<1e-12);
% Nonuniform volume levels are weighted by actual volume, not row count.
r.sensorXYZ=[.5 .5 .2 .5 .5 .8]; r.curves.volume=c.h.^3;
q=tankCalibrationCoverage(r);
assert(abs(q.blindVolume-(.2^3+1-.8^3))<1e-12);
% Repeated volumes are zero-width and must not contribute.
r.curves.volume=[0;.1;.2;.2;.6;.8;.9;1]; q=tankCalibrationCoverage(r);
assert(all(q.intervals(:,2)>q.intervals(:,1)));
assert(abs(sum(q.intervals(:,2)-q.intervals(:,1))-1)<1e-12);
disp('Calibration coverage tests passed.');
end
