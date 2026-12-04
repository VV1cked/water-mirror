function result = calibrateTankDirections(mesh,xyz,ids,directions,nLevels,progress,attitudeAxes)
% CALIBRATETANKDIRECTIONS Sample the forward calibration in h, not in V.
% Directions are rows in STL coordinates; angles are reference values only.
% Each curve uses equally spaced h plus all sensor endpoint projections.
% progress(done,total) returns true to continue; checked before each
% sample. Cancellation preserves complete directions only.
if nargin<6 || isempty(progress), progress=@(~,~)true; end
if nargin<7, attitudeAxes=[]; end
[B,attitudeAxes]=tankAttitudeFrame(attitudeAxes);
directions=tankInertiaDirections(directions);
validateattributes(nLevels,{'numeric'},{'real','finite','scalar','integer','>=',2,'<=',2001});
validateattributes(ids,{'numeric'},{'real','finite','vector','integer','positive','nonempty'});

ids=double(ids(:)); xyz=double(xyz);
sensors=prepareTankSensors(mesh,xyz);
if isempty(sensors)||numel(ids)~=numel(sensors)||numel(unique(ids))~=numel(ids)
    error('calibrateTank:Sensors','Provide at least one sensor with a unique ID per row.');
end
bad=find(~[sensors.valid],1);
if ~isempty(bad)
    error('calibrateTank:InvalidSensor','S%d: %s (%s). Fix or delete invalid sensors.', ...
        ids(bad),sensors(bad).status,sensors(bad).detail);
end
ns=numel(sensors); total=size(directions,1);
if total*(nLevels+2*ns)>200000 || total*(nLevels+2*ns)*ns>2000000
    error('calibrateTank:Size','Too many samples for prototype. Reduce directions, levels or sensors.');
end
result=struct('version',5,'capacity',mesh.capacity,'vertices',mesh.P,'faces',mesh.T, ...
    'sensorXYZ',xyz,'sensorIDs',ids,'attitudeAxes',attitudeAxes,'directions',directions, ...
    'nLevels',nLevels,'totalPairs',total,'completedPairs',0,'sampleCount',0, ...
    'cancelled',false,'seconds',0);
template=struct('alphaDeg',NaN,'betaDeg',NaN,'inertia',nan(3,1),'n',nan(3,1), ...
    'h',[],'volume',[],'area',[],'wetLength',[],'wetFraction',[], ...
    'sensitivity',[],'sensitivityLeft',[],'sensitivityRight',[], ...
    'sensitivityState',[],'activeCount',[],'massCenter',[]);
result.curves=repmat(template,0,1);
timer=tic;
fullCenter=meshMassCenter(mesh,[0;0;1],max(mesh.P(:,3))+mesh.scale);
if any(~isfinite(fullCenter)), error('calibrateTank:MassCenter','Invalid full-tank centroid.'); end
for i=1:total
    inertia=directions(i,:).'; n=-inertia;
    angles=tankInertiaAngles(inertia,attitudeAxes);
    proj=mesh.Q*n+mesh.anchor*n; lo=min(proj); hi=max(proj);
    ends=[xyz(:,1:3)*n,xyz(:,4:6)*n];
    % Endpoint levels within boundary tolerance may lie just outside.
    extra=min(hi,max(lo,ends(:)));
    hh=unique([linspace(lo,hi,nLevels).';extra]);
    count=numel(hh); vol=nan(count,1); area=nan(count,1);
    wet=nan(count,ns); frac=wet; G=nan(count,3);
    for j=1:count
        if ~progress(result.completedPairs+(j-1)/count,total)
            result.cancelled=true; result.seconds=toc(timer); return;
        end
        h=hh(j);
        if j==1
            V=0; A=0; state='empty'; g=nan(3,1);
        elseif j==count
            V=mesh.capacity; A=0; state='full'; g=fullCenter;
        else
            [~,A,V,~,g]=meshGeometry(mesh,n,h,'both');
            state='plane';
            if ~isfinite(V)||~isfinite(A)
                error('calibrateTank:Geometry','Nonfinite geometry at inertia=[%g %g %g] h=%g.',inertia,h);
            end
            vt=128*eps(mesh.capacity);
            if V < -vt || V > mesh.capacity+vt || V < vol(j-1)-vt
                error('calibrateTank:Volume','Invalid or decreasing volume at inertia=[%g %g %g] h=%g.',inertia,h);
            end
            % Negative areas beyond roundoff indicate invalid geometry.
            at=128*eps(mesh.scale^2);
            if A < -at
                error('calibrateTank:Area','Negative section area at inertia=[%g %g %g] h=%g.',inertia,h);
            end
            A=max(0,A);
            V=max(vol(j-1),min(mesh.capacity,max(0,V)));
        end
        if V==0, g=nan(3,1);
        elseif V==mesh.capacity, g=fullCenter;
        elseif any(~isfinite(g)), error('calibrateTank:MassCenter','Nonfinite center at inertia=[%g %g %g] h=%g.',inertia,h);
        end
        G(j,:)=g(:).';
        vol(j)=V; area(j)=A;
        r=readTankSensors(sensors,n,h,state);
        wet(j,:)=[r.wetLength]; frac(j,:)=[r.wetFraction];
        if any(~isfinite(wet(j,:)))||any(~isfinite(frac(j,:)))
            error('calibrateTank:Reading','Invalid sensor reading at inertia=[%g %g %g] h=%g.',inertia,h);
        end
    end
    [KL,KR]=calibrationSensitivityLimits(mesh,n,hh,vol,area,sensors,wet);
    % Primary sensitivity is right-hand (filling), except when the right
    % volume side does not exist: then use the left-hand limit.
    K=KR; Kstate=zeros(size(K),'uint8');
    useLeft=isnan(KR); K(useLeft)=KL(useLeft); Kstate(useLeft)=1;
    if any(isnan(K(:)))
        error('calibrateTank:Sensitivity','No admissible sensitivity limit.');
    end
    active=sum(isfinite(K)&K>0,2);
    c=template; c.alphaDeg=angles(1); c.betaDeg=angles(2); c.inertia=inertia; c.n=n;
    c.h=hh; c.volume=vol; c.area=area; c.wetLength=wet; c.wetFraction=frac;
    c.sensitivity=K; c.sensitivityLeft=KL; c.sensitivityRight=KR;
    c.sensitivityState=Kstate; c.activeCount=active; c.massCenter=G;
    result.curves(end+1,1)=c;
    result.completedPairs=result.completedPairs+1; result.sampleCount=result.sampleCount+count;
end
result.seconds=toc(timer);
end
