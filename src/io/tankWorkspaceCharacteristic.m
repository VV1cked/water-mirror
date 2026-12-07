function out=tankWorkspaceCharacteristic(result,metric,component,scope,format,options)
% Export a numerical characteristic independent of the GUI.
% Full-domain function inputs: SI V (or total signal percent for inverse),
% Ix,Iy,Iz. Direction-only diagnostics accept Ix,Iy,Iz.
% Exact evaluates the immutable geometric snapshot; Nearest snaps to a
% completed unit direction (and, for forward fields, sampled volume).
% Linear/PCHIP approximate h(V) within the nearest sampled direction;
% evaluate the original sensor laws at that h, preserving jumps.
% No Cartesian interpolation of the sphere or smoothing over sensor jumps.
if nargin<6, options=struct(); end
if isempty(result)||result.completedPairs<1, error('No completed calibration directions.'); end
if any(metric==[16 19 20])&&component==0, component=numel(result.sensorIDs)+1; end
if ~isfield(options,'pair'), options.pair=1; end
if ~isfield(options,'mode'), options.mode=1; end
if ~isfield(options,'fill'), options.fill=.5; end
if ~isfield(options,'branch'), options.branch=-1; end
if ~isfield(options,'ranges'), options.ranges=[]; end
if ~isfield(options,'method'), options.method='Exact'; end
if ~isfield(options,'grid'), options.grid=[]; end
if ~isfield(options,'influence'), options.influence=[]; end
if ~any(strcmp(options.method,{'Exact','Nearest','Linear','PCHIP'})), error('Unknown evaluation method.'); end
if ~any(strcmp(scope,{'Full domain','Current slice'})), error('Unknown export scope.'); end
mesh=prepareTankMesh(result.vertices,result.faces);
sensors=prepareTankSensors(mesh,result.sensorXYZ); L=[sensors.length];
% Stored normals are authoritative in both angular v4 and directional v5.
% Do not migrate/deduplicate here: options.pair refers to the original curves.
D=-reshape([result.curves(1:result.completedPairs).n],3,result.completedPairs).';
fullCenter=result.curves(1).massCenter(end,:);
nominal=D(options.pair,:);
isFull=strcmp(scope,'Full domain');
if strcmp(format,'Table')
    out=makeTable(); return;
end
if ~strcmp(format,'Function'), error('Unknown export format.'); end
if metric==19
    out=@(V)envelope(V); return;
end
if metric==11
    out=@(Ix,Iy,Iz)at(0,[Ix Iy Iz],metric); return;
end
if isFull
    if metric==10, out=@(Ix,Iy,Iz)at(0,[Ix Iy Iz],metric);
    else, out=@(V,Ix,Iy,Iz)at(V,[Ix Iy Iz],metric); end
elseif any(metric==[16 20])
    out=@(V)family(V);
elseif any(metric==[10 11])
    out=@()at(0,nominal,metric);
elseif options.mode==1||any(metric==[9 17])
    out=@(V)at(V,nominal,metric);
elseif options.mode<=4
    out=@(x)slice(x,0);
else
    out=@(x,y)slice(x,y);
end

function y=slice(x,z)
    spec=tankInertiaPlotSpec(options.mode); I=nominal; V=options.fill*mesh.capacity;
    if spec(1)==0, V=x; else, I(spec(1))=x; end
    if spec(2)>0, I(spec(2))=z; end
    j=spec(4); k=setdiff(1:3,j);
    rad=1-sum(I(k).^2);
    if rad<-1e-12, error('Outside the unit sphere.'); end
    I(j)=options.branch*sqrt(max(0,rad));
    y=at(V,I,metric);
end
function [I,k]=direction(I)
    validateattributes(I,{'numeric'},{'real','finite','numel',3});
    I=double(I(:).');
    if abs(norm(I)-1)>1e-9, error('Ix,Iy,Iz must describe a unit direction.'); end
    I=I/norm(I);
    if ~isempty(options.ranges)&&size(options.ranges,1)==3
        if any(I<options.ranges(:,1).'-1e-10|I>options.ranges(:,2).'+1e-10)
            error('Direction outside calibrated component bounds.');
        end
    elseif any(I<min(D,[],1)-1e-10|I>max(D,[],1)+1e-10)
        error('Direction outside calibrated component bounds.');
    end
    [dist,k]=min(sum(bsxfun(@minus,D,I).^2,2));
    if result.cancelled&&dist>1e-20, error('Direction not available in partial calibration.'); end
    if ~strcmp(options.method,'Exact'), I=D(k,:); end
end
function [y,included]=at(V,I,m)
    included=[];
    [I,k]=direction(I); n=-I.';
    if m==17
        q=tankSumCalibration(mesh,sensors,n);
        [y,included,hBounds]=tankInvertSum(q,V);
        if any(strcmp(options.method,{'Linear','PCHIP'}))&&all(isfinite(hBounds))
            c=result.curves(k); y=interp1(c.h,c.volume,hBounds,lower(options.method));
        end
        return;
    elseif any(m==[10 11])
        q=tankSumCalibration(mesh,sensors,n);
        r=struct('sensorXYZ',result.sensorXYZ,'capacity',mesh.capacity,'curves', ...
            struct('alphaDeg',0,'betaDeg',0,'n',n,'h',q.h,'volume',q.volume));
        cc=tankCalibrationCoverage(r);
        if m==10, y=cc.intervals; else, y=cc.blindPercent; end
        return;
    end
    validateattributes(V,{'numeric'},{'real','finite','scalar','>=',0,'<=',mesh.capacity});
    if V==0||V==mesh.capacity
        q=tankCharacteristicSample(mesh,sensors,n,V,fullCenter,any(m==[4 5 6 7 18]));
    elseif strcmp(options.method,'Nearest')
        c=result.curves(k); [~,j]=min(abs(c.volume-V));
        q=c; fields={'h','area','wetLength','wetFraction','sensitivity','sensitivityLeft','sensitivityRight','activeCount','massCenter'};
        for t=1:numel(fields), f=fields{t}; A=c.(f); q.(f)=A(j,:); end
        q.valid=true; q.fullCenter=fullCenter;
    else
        q=sampleAt(V,I,k,m);
    end
    if m==9, m=8; end
    if any(m==[16 19 20]), code=1; else, code=m; end
    y=tankCalibrationPlotValues(q,code,result.sensorIDs,1,L);
    if m==20, y=y-atResponse(V,nominal); end
    if component>0, y=y(:,component); end
end
function y=atResponse(V,I)
    [I,k]=direction(I);
    if V==0, wet=zeros(size(L));
    elseif V==mesh.capacity, wet=L;
    elseif strcmp(options.method,'Nearest')
        c=result.curves(k); [~,j]=min(abs(c.volume-V)); wet=c.wetLength(j,:);
    else
        q=sampleAt(V,I,k,1); wet=q.wetLength;
    end
    y=[100*wet./L,100*sum(wet)/sum(L)];
end
function q=sampleAt(V,I,k,m)
    n=-I.';
    needSensitivity=any(m==[4 5 6 7 18]);
    if any(strcmp(options.method,{'Linear','PCHIP'}))&&V>0&&V<mesh.capacity
        c=result.curves(k); [vv,ix]=unique(c.volume);
        % Repeated volume can have multiple plane positions. Do not
        % interpolate across this ambiguity.
        if numel(vv)==numel(c.volume)
            h=interp1(vv,c.h(ix),V,lower(options.method));
            q=tankCharacteristicSample(mesh,sensors,n,V,fullCenter,needSensitivity,h);
            return;
        end
    end
    q=tankCharacteristicSample(mesh,sensors,n,V,fullCenter,needSensitivity);
end
function A=family(V)
    validateattributes(V,{'numeric'},{'real','finite','scalar','>=',0,'<=',mesh.capacity});
    A=nan(size(D,1),1);
    for k=1:size(D,1)
        try, A(k,:)=at(V,D(k,:),metric); catch, end
    end
end
function y=envelope(V)
    A=family(V); [lo,hi]=tankInfluenceBounds(A.'); y=[lo hi];
end
function T=makeTable()
    if any(metric==[16 19 20])
        q=options.influence;
        if isempty(q), q=tankResponseInfluence(result,options.pair); end
        if q.cancelled, error('Influence calculation incomplete.'); end
        j=component; if j==0, j=numel(L)+1; end
        A=q.response(:,:,j);
        if metric==19
            [lo,hi]=tankInfluenceBounds(A);
            T=tankDataTable(q.volume,lo,hi,sum(isfinite(A),2),'VariableNames',{'V_m3','Min_pct','Max_pct','ValidDirections'});
        else
            if metric==20, A=bsxfun(@minus,A,A(:,q.nominal)); end
            [vv,kk]=ndgrid(q.volume,1:size(D,1));
            M=[vv(:),D(kk(:),:),A(:)];
            label='Response_pct'; if metric==20, label='Deviation_pp'; end
            T=tankArrayTable(M,'VariableNames',{'V_m3','Ix','Iy','Iz',label});
        end
        return;
    end
    if metric==17
        T=[]; ix=options.pair; if isFull, ix=1:result.completedPairs; end
        for k=ix
            c=result.curves(k);
            t=tankSumSegments(tankSumCalibration(mesh,sensors,c.n,c.h));
            d=repmat(D(k,:),numel(t.SignalStart_pct),1);
            t=tankJoinTables(tankArrayTable(d,'VariableNames',{'Ix','Iy','Iz'}),t,2);
            if isempty(T), T=t; else, T=tankJoinTables(T,t,1); end %#ok<AGROW>
        end
        return;
    end
    if any(metric==[10 11])
        T=[]; ix=options.pair; if isFull||metric==11, ix=1:result.completedPairs; end
        cc=tankCalibrationCoverage(result);
        for k=ix
            if metric==10, A=cc(k).intervals; labels={'Vstart_m3','Vend_m3','Responsive'};
            else, A=[cc(k).blindPercent cc(k).blindVolume cc(k).largestBlindVolume]; labels={'Blind_pct','Blind_m3','LargestBlind_m3'}; end
            t=tankArrayTable([repmat(D(k,:),size(A,1),1),A],'VariableNames',[{'Ix','Iy','Iz'},labels]);
            if isempty(T), T=t; else, T=tankJoinTables(T,t,1); end %#ok<AGROW>
        end
        return;
    end
    code=metric; if code==9, code=8; end
    if ~isFull&&options.mode>1
        q=options.grid;
        if isempty(q), error('No current plot grid.'); end
        T=rows(q,q.volume(:),q.inertia,q.alpha,q.beta,q.status,code);
        return;
    end
    T=[]; ix=options.pair; if isFull, ix=1:result.completedPairs; end
    for k=ix
        c=result.curves(k); q=c; q.valid=true(size(c.volume)); q.fullCenter=fullCenter;
        t=rows(q,c.volume,repmat(D(k,:),numel(c.volume),1), ...
            repmat(c.alphaDeg,numel(c.volume),1),repmat(c.betaDeg,numel(c.volume),1), ...
            repmat({'OK'},numel(c.volume),1),code);
        if isempty(T), T=t; else, T=tankJoinTables(T,t,1); end %#ok<AGROW>
    end
end
function T=rows(q,V,I,a,b,status,code)
    [z,names,label]=tankCalibrationPlotValues(q,code,result.sensorIDs,1,L);
    if component>0, z=z(:,component); names=names(component); end
    names=matlab.lang.makeUniqueStrings(matlab.lang.makeValidName(cellfun(@(s)[s '_' label],names,'UniformOutput',false)));
    T=tankArrayTable([V,100*V/mesh.capacity,I,a(:),b(:),z], ...
        'VariableNames',[{'V_m3','Fill_pct','Ix','Iy','Iz','Roll_deg','Pitch_deg'},names(:).']);
    T.Status=status(:);
    if isstruct(T), T.Properties.VariableNames{end+1}='Status'; end
end
end
