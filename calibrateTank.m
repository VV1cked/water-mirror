function result = calibrateTank(mesh,xyz,ids,alphaDeg,betaDeg,nLevels,progress,attitudeAxes)
% CALIBRATETANK Sample the forward calibration in h, not in V.
% Angles in degrees, coordinates/lengths in m, volumes in m^3.
% Each curve uses equally spaced h plus all sensor endpoint projections.
% progress(done,total) returns true to continue; checked before each
% sample. Cancellation preserves complete angle pairs only.
if nargin<7 || isempty(progress), progress=@(~,~)true; end
if nargin<8, attitudeAxes=[]; end
[B,attitudeAxes]=tankAttitudeFrame(attitudeAxes);
validateattributes(alphaDeg,{'numeric'},{'real','finite','vector','nonempty'});
validateattributes(betaDeg,{'numeric'},{'real','finite','vector','nonempty'});
validateattributes(nLevels,{'numeric'},{'real','finite','scalar','integer','>=',2,'<=',2001});
validateattributes(ids,{'numeric'},{'real','finite','vector','integer','positive','nonempty'});
alphaDeg=unique(double(alphaDeg(:)),'sorted');
betaDeg=unique(double(betaDeg(:)),'sorted');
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
ns=numel(sensors); total=numel(alphaDeg)*numel(betaDeg);
if total*(nLevels+2*ns)>200000 || total*(nLevels+2*ns)*ns>2000000
    error('calibrateTank:Size','Too many samples for prototype. Reduce angles, levels or sensors.');
end
result=struct('version',4,'capacity',mesh.capacity,'vertices',mesh.P,'faces',mesh.T, ...
    'sensorXYZ',xyz,'sensorIDs',ids,'attitudeAxes',attitudeAxes,'alphaDeg',alphaDeg,'betaDeg',betaDeg, ...
    'nLevels',nLevels,'totalPairs',total,'completedPairs',0,'sampleCount',0, ...
    'cancelled',false,'seconds',0);
template=struct('alphaDeg',NaN,'betaDeg',NaN,'n',nan(3,1), ...
    'h',[],'volume',[],'area',[],'wetLength',[],'wetFraction',[], ...
    'sensitivity',[],'sensitivityLeft',[],'sensitivityRight',[], ...
    'sensitivityState',[],'activeCount',[],'massCenter',[]);
result.curves=repmat(template,0,1);
timer=tic;
fullCenter=meshMassCenter(mesh,[0;0;1],max(mesh.P(:,3))+mesh.scale);
if any(~isfinite(fullCenter)), error('calibrateTank:MassCenter','Invalid full-tank centroid.'); end
for ia=1:numel(alphaDeg)
 for ib=1:numel(betaDeg)
    n=tankAttitudeNormal(tankAttitudeRadians([alphaDeg(ia);betaDeg(ib)]),B);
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
                error('calibrateTank:Geometry','Nonfinite geometry at alpha=%g beta=%g h=%g.',alphaDeg(ia),betaDeg(ib),h);
            end
            vt=128*eps(mesh.capacity);
            if V < -vt || V > mesh.capacity+vt || V < vol(j-1)-vt
                error('calibrateTank:Volume','Invalid or decreasing volume at alpha=%g beta=%g h=%g.',alphaDeg(ia),betaDeg(ib),h);
            end
            % Negative areas beyond roundoff indicate invalid geometry.
            at=128*eps(mesh.scale^2);
            if A < -at
                error('calibrateTank:Area','Negative section area at alpha=%g beta=%g h=%g.',alphaDeg(ia),betaDeg(ib),h);
            end
            A=max(0,A);
            V=max(vol(j-1),min(mesh.capacity,max(0,V)));
        end
        if V==0, g=nan(3,1);
        elseif V==mesh.capacity, g=fullCenter;
        elseif any(~isfinite(g)), error('calibrateTank:MassCenter','Nonfinite center at alpha=%g beta=%g h=%g.',alphaDeg(ia),betaDeg(ib),h);
        end
        G(j,:)=g(:).';
        vol(j)=V; area(j)=A;
        r=readTankSensors(sensors,n,h,state);
        wet(j,:)=[r.wetLength]; frac(j,:)=[r.wetFraction];
        if any(~isfinite(wet(j,:)))||any(~isfinite(frac(j,:)))
            error('calibrateTank:Reading','Invalid sensor reading at alpha=%g beta=%g h=%g.',alphaDeg(ia),betaDeg(ib),h);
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
    c=template; c.alphaDeg=alphaDeg(ia); c.betaDeg=betaDeg(ib); c.n=n;
    c.h=hh; c.volume=vol; c.area=area; c.wetLength=wet; c.wetFraction=frac;
    c.sensitivity=K; c.sensitivityLeft=KL; c.sensitivityRight=KR;
    c.sensitivityState=Kstate; c.activeCount=active; c.massCenter=G;
    result.curves(end+1,1)=c;
    result.completedPairs=result.completedPairs+1; result.sampleCount=result.sampleCount+count;
 end
end
result.seconds=toc(timer);
end
