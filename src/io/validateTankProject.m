function [p,mesh,sensors] = validateTankProject(p)
% Versioned data-only project. Rebuild all derived geometry on load.
required(p,{'format','version','vertices','faces','sensorXYZ','sensorIDs', ...
    'nextSensorID','anglesDeg','volume','solver','driftHistory','showSensors', ...
    'history','selectedTab','viewAngles','calibration'});
if ~ischar(p.format)||~strcmp(p.format,'water-mirror-project')||~isequal(p.version,1)
    error('validateTankProject:Version','Unsupported water-mirror project format/version.');
end
mesh=prepareTankMesh(p.vertices,p.faces);
p.vertices=mesh.P; p.faces=mesh.T;
validateattributes(p.sensorXYZ,{'numeric'},{'real','2d','ncols',6});
if any(isinf(p.sensorXYZ(:))), error('Invalid sensor coordinates.'); end
p.sensorXYZ=double(p.sensorXYZ);
p.sensorIDs=checkIDs(p.sensorIDs,size(p.sensorXYZ,1));
validateattributes(p.nextSensorID,{'numeric'},{'real','finite','scalar','integer','positive','<=',flintmax});
if any(p.sensorIDs>=p.nextSensorID), error('Next sensor ID must exceed all existing IDs.'); end
sensors=prepareTankSensors(mesh,p.sensorXYZ); % preserve invalid drafts
if ~isfield(p,'attitudeAxes'), p.attitudeAxes=[1;2]; end
[~,p.attitudeAxes]=tankAttitudeFrame(p.attitudeAxes);
validateattributes(p.anglesDeg,{'numeric'},{'real','finite','numel',2});
validateattributes(p.volume,{'numeric'},{'real','finite','scalar','>=',0,'<=',mesh.capacity+4*eps(mesh.capacity)});
p.volume=min(double(p.volume),mesh.capacity);
checkInteger(p.solver,1,3); checkInteger(p.history,1,2);
checkInteger(p.driftHistory,0,1); checkInteger(p.showSensors,0,1);
if ~isfield(p,'displayUnits'), p.displayUnits=1; end
checkInteger(p.displayUnits,1,4);
checkInteger(p.selectedTab,1,4); % 1 diagnostics, 2 Model, 3 calibration, legacy 4 Model
validateattributes(p.viewAngles,{'numeric'},{'real','finite','numel',2});
p.anglesDeg=double(p.anglesDeg(:)); p.viewAngles=double(p.viewAngles(:).');
c=p.calibration;
required(c,{'ranges','levelsText','metric','pair','result','stale'});
% Preserve unfinished input settings; actual calibration validates ranges.
validateattributes(c.ranges,{'numeric'},{'real','2d','ncols',3});
if ~any(size(c.ranges,1)==[2 3])||any(isinf(c.ranges(:)))||~ischar(c.levelsText)||size(c.levelsText,1)>1
    error('Invalid calibration settings.');
end
if isfield(c,'rangeMode'), checkInteger(c.rangeMode,1,2); end
if isfield(c,'angleRanges')
    validateattributes(c.angleRanges,{'numeric'},{'real','size',[3 3]});
    if any(isinf(c.angleRanges(:))), error('Invalid angle ranges.'); end
end
checkInteger(c.metric,1,20); checkInteger(c.stale,0,1);
if isfield(c,'calibratedRanges')&&~isempty(c.calibratedRanges)
    validateattributes(c.calibratedRanges,{'numeric'},{'real','finite','size',[3 3]});
end
if isfield(c,'plotAxes'), checkInteger(c.plotAxes,1,10); end
if isfield(c,'plotBranch')
    validateattributes(c.plotBranch,{'numeric'},{'real','finite','scalar'});
    if abs(c.plotBranch)~=1, error('Invalid direction branch.'); end
end
if isfield(c,'plotComponent'), checkInteger(c.plotComponent,0,flintmax); end
if isfield(c,'fixedFillText')&&(~ischar(c.fixedFillText)||size(c.fixedFillText,1)>1)
    error('Invalid fixed fill text.');
end
if isempty(c.result)
    checkInteger(c.pair,1,1); c.result=[]; c.stale=false;
else
    r=validateCalibration(c.result);
    checkInteger(c.pair,1,max(1,r.completedPairs));
    % A saved snapshot may deliberately be stale. Never mark different
    % geometry or sensors as current, even if the stored flag says so.
    matches=isequal(r.vertices,mesh.P)&&isequal(r.faces,mesh.T)&& ...
        isequal(r.sensorXYZ,p.sensorXYZ)&&isequal(r.sensorIDs,p.sensorIDs)&& ...
        (r.version==5||isequal(r.attitudeAxes,p.attitudeAxes));
    if r.version==5&&~isequal(r.attitudeAxes,p.attitudeAxes), r=tankReframeCalibration(r,p.attitudeAxes); end
    c.stale=logical(c.stale)||~matches;
    c.result=r;
end
p.calibration=c;
end

function r=validateCalibration(r)
required(r,{'version','capacity','vertices','faces','sensorXYZ','sensorIDs', ...
    'nLevels','totalPairs','completedPairs','sampleCount', ...
    'cancelled','seconds','curves'});
if ~isscalar(r.version)||~any(r.version==[3 4 5]), error('Unsupported embedded calibration version.'); end
legacy=isequal(r.version,3); directional=isequal(r.version,5);
if ~isfield(r,'attitudeAxes'), r.attitudeAxes=[1;2]; end
[B,r.attitudeAxes]=tankAttitudeFrame(r.attitudeAxes);
m=prepareTankMesh(r.vertices,r.faces);
validateattributes(r.capacity,{'numeric'},{'real','finite','scalar','positive'});
if abs(r.capacity-m.capacity)>4*eps(m.capacity), error('Calibration capacity mismatch.'); end
validateattributes(r.sensorXYZ,{'numeric'},{'real','finite','2d','ncols',6,'nonempty'});
r.sensorIDs=checkIDs(r.sensorIDs,size(r.sensorXYZ,1));
s=prepareTankSensors(m,r.sensorXYZ); ns=numel(s);
if any(~[s.valid]), error('Invalid sensor in calibration snapshot.'); end
if directional
    required(r,{'directions'});
    validateattributes(r.directions,{'numeric'},{'real','finite','2d','ncols',3,'nonempty'});
    if any(abs(sum(r.directions.^2,2)-1)>1e-12)||size(unique(round(r.directions*1e13),'rows'),1)~=size(r.directions,1)
        error('Invalid unit direction grid.');
    end
    totalDirections=size(r.directions,1);
else
    required(r,{'alphaDeg','betaDeg'});
    validateattributes(r.alphaDeg,{'numeric'},{'real','finite','vector','nonempty'});
    validateattributes(r.betaDeg,{'numeric'},{'real','finite','vector','nonempty'});
    if any(diff(r.alphaDeg(:))<=0)||any(diff(r.betaDeg(:))<=0), error('Invalid angle grid.'); end
    totalDirections=numel(r.alphaDeg)*numel(r.betaDeg);
end
validateattributes(r.nLevels,{'numeric'},{'real','finite','scalar','integer','>=',2});
checkInteger(r.totalPairs,1,totalDirections);
if r.totalPairs~=totalDirections, error('Invalid calibration grid size.'); end
checkInteger(r.completedPairs,0,r.totalPairs); checkInteger(r.cancelled,0,1);
if ~r.cancelled&&r.completedPairs~=r.totalPairs, error('Incomplete calibration without cancellation.'); end
validateattributes(r.sampleCount,{'numeric'},{'real','finite','scalar','integer','nonnegative'});
validateattributes(r.seconds,{'numeric'},{'real','finite','scalar','nonnegative'});
if ~isstruct(r.curves)||numel(r.curves)~=r.completedPairs, error('Invalid curve count.'); end
total=0;
if legacy
    fullCenter=meshMassCenter(m,[0;0;1],max(m.P(:,3))+m.scale);
    if isempty(r.curves), r.curves=addEmptyMassCenterField(r.curves); end
end
for i=1:numel(r.curves)
    c=r.curves(i);
    required(c,{'alphaDeg','betaDeg','n','h','volume','area','wetLength','wetFraction', ...
        'sensitivity','sensitivityLeft','sensitivityRight','sensitivityState','activeCount'});
    validateattributes(c.n,{'numeric'},{'real','finite','size',[3 1]});
    if directional
        required(c,{'inertia'});
        if ~isequal(c.inertia,r.directions(i,:).')||~isequal(c.n,-c.inertia)
            error('Calibration inertia/normal mismatch.');
        end
        a=tankInertiaAngles(c.inertia,r.attitudeAxes);
        if norm([c.alphaDeg;c.betaDeg]-a)>1e-10, error('Invalid reference angles.'); end
    else
        ia=floor((i-1)/numel(r.betaDeg))+1; ib=mod(i-1,numel(r.betaDeg))+1;
        if ~isequal(c.alphaDeg,r.alphaDeg(ia))||~isequal(c.betaDeg,r.betaDeg(ib)), error('Invalid calibration angle pair.'); end
        expectedN=tankAttitudeNormal(tankAttitudeRadians([c.alphaDeg;c.betaDeg]),B);
        if norm(c.n-expectedN)>1e-12, error('Calibration normal does not match attitude axes.'); end
    end
    validateattributes(c.h,{'numeric'},{'real','finite','column'});
    k=numel(c.h); checkInteger(k,2,r.nLevels+2*ns);
    if any(diff(c.h)<=0), error('Invalid calibration levels.'); end
    for name={'volume','area','activeCount'}
        validateattributes(c.(name{1}),{'numeric'},{'real','finite','nonnegative','size',[k 1]});
    end
    if c.volume(1)~=0||c.volume(end)~=r.capacity||any(diff(c.volume)<0)|| ...
            c.area(1)~=0||c.area(end)~=0
        error('Invalid calibration volume/area endpoints.');
    end
    for name={'wetLength','wetFraction'}
        validateattributes(c.(name{1}),{'numeric'},{'real','finite','nonnegative','size',[k ns]});
    end
    if any(c.wetFraction(:)>1), error('Invalid wet fraction.'); end
    for name={'sensitivity','sensitivityLeft','sensitivityRight','sensitivityState'}
        validateattributes(c.(name{1}),{'numeric'},{'real','size',[k ns]});
    end
    % Infinite sensitivity is allowed. Only absent directional sides
    % outside the volume domain may contain NaN.
    if any(isnan(c.sensitivity(:)))|| ...
            ~isequal(isnan(c.sensitivityLeft),repmat(c.volume==0,1,ns))|| ...
            ~isequal(isnan(c.sensitivityRight),repmat(c.volume==r.capacity,1,ns))
        error('Invalid calibration sensitivity limits.');
    end
    expected=c.sensitivityRight; left=isnan(expected);
    expected(left)=c.sensitivityLeft(left);
    if ~isequal(c.sensitivity,expected)|| ...
            ~isequal(double(c.sensitivityState),double(left))|| ...
            ~isequal(c.activeCount,sum(isfinite(expected)&expected>0,2))
        error('Invalid primary sensitivity metadata.');
    end
    if legacy
        G=nan(k,3);
        for j=find(c.volume>0).'
            if c.volume(j)==r.capacity, g=fullCenter;
            else, g=meshMassCenter(m,c.n,c.h(j)); end
            G(j,:)=g(:).';
        end
        r.curves(i).massCenter=G; c.massCenter=G;
    end
    required(c,{'massCenter'});
    validateattributes(c.massCenter,{'numeric'},{'real','size',[k 3]});
    if any(any(~isnan(c.massCenter(c.volume==0,:))))|| ...
            any(any(~isfinite(c.massCenter(c.volume>0,:))))
        error('Invalid calibration mass center.');
    end
    total=total+k;
end
if total~=r.sampleCount, error('Invalid calibration sample count.'); end
if ~directional, r.version=4; end
end
function curves=addEmptyMassCenterField(curves)
% Add schema even for an empty struct array without creating a curve.
fields=fieldnames(curves); fields{end+1}='massCenter';
values=cell(numel(fields),1); curves=repmat(cell2struct(values,fields,1),0,1);
end
function ids=checkIDs(ids,count)
if ~isnumeric(ids)||~isreal(ids)||numel(ids)~=count|| ...
        any(~isfinite(ids(:)))||any(ids(:)<1|ids(:)>flintmax|ids(:)~=fix(ids(:)))|| ...
        numel(unique(ids(:)))~=count
    error('Invalid sensor IDs.');
end
ids=double(ids(:));
end
function checkInteger(x,lo,hi)
if islogical(x), x=double(x); end
validateattributes(x,{'numeric'},{'real','finite','scalar','integer','>=',lo,'<=',hi});
end
function required(s,names)
if ~isstruct(s)||~isscalar(s)||~all(isfield(s,names)), error('Missing or invalid project fields.'); end
end
