function [wet,fraction]=calibrationSensorReadings(sensors,n,hh,endStates)
% Numeric calibration readouts for one direction and all sampled levels.
% Sensors have already passed prepareTankSensors. The first/last rows are
% the empty/full cavity states. Match planeSegment's snapped closed wet side
% and scaled crossing fractions without building per-sample UI structures.
% endStates=false evaluates arbitrary finite plane heights without overriding
% the first/last rows as empty/full (used by exact common-volume queries).
if nargin<4, endStates=true; end
hh=hh(:); count=numel(hh); ns=numel(sensors);
fraction=zeros(count,ns);
for k=1:ns
    s=sensors(k);
    d0=n.'*s.p0-hh; d1=n.'*s.p1-hh;
    if any(~isfinite(d0))||any(~isfinite(d1))
        error('calibrateTank:Reading','Nonfinite sensor projection.');
    end
    scale=max(abs([s.p0;s.p1]));
    tolerance=16*eps(max(scale,abs(hh)));
    d0(abs(d0)<=tolerance)=0; d1(abs(d1)<=tolerance)=0;
    f=zeros(count,1); f(d0<=0 & d1<=0)=1;
    crossing=(d0<=0 & d1>0)|(d0>0 & d1<=0);
    a=abs(d0(crossing)); b=abs(d1(crossing)); scale=max(a,b);
    a=a./scale; b=b./scale; t=a./(a+b);
    reverse=d0(crossing)>0; t(reverse)=1-t(reverse);
    f(crossing)=t;
    fraction(:,k)=f;
end
if endStates, fraction(1,:)=0; fraction(end,:)=1; end
wet=bsxfun(@times,fraction,[sensors.length]);
end
