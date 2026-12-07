function out=tankInertiaPlotGrid(result,mode,pair,fill,branch,progress)
% Slice the sampled unit sphere; no new directions or interpolated readings.
if nargin<6||isempty(progress), progress=@(~,~)true; end
validateattributes(fill,{'numeric'},{'real','finite','scalar','>=',0,'<=',1});
validateattributes(branch,{'numeric'},{'scalar','real','finite'});
if abs(branch)~=1, error('Branch must be +1 or -1.'); end
s=tankInertiaPlotSpec(mode); D=result.directions; c=result.curves(pair);
mesh=prepareTankMesh(result.vertices,result.faces);
sensors=prepareTankSensors(mesh,result.sensorXYZ); ns=numel(sensors);
keep=branch*D(:,s(4))>=-1e-12;
if s(3)>0, keep=keep&abs(D(:,s(3))-c.inertia(s(3)))<=1e-12; end
idx=find(keep); if isempty(idx), error('No directions in this slice.'); end
tri=zeros(0,3);
if mode<=4
    [X,order]=sort(D(idx,s(1))); idx=idx(order);
    Y=zeros(size(X)); F=fill+zeros(size(X)); indices=idx;
elseif mode<=7
    [y,order]=sort(D(idx,s(2))); idx=idx(order);
    [X,Y]=meshgrid(linspace(0,1,result.nLevels),y);
    F=X; indices=repmat(idx,1,size(X,2));
else
    X=D(idx,s(1)); Y=D(idx,s(2)); F=fill+zeros(size(X)); indices=idx;
    if numel(X)>=3&&rank([X-X(1),Y-Y(1)],1e-12)==2
        tri=delaunay(X,Y);
    end
end
count=numel(X);
if count>200000||count*ns>2000000, error('Too many plot points.'); end
Q=D(indices(:),:); alpha=zeros(count,1); beta=alpha;
for j=1:count
    a=tankInertiaAngles(Q(j,:),result.attitudeAxes); alpha(j)=a(1); beta(j)=a(2);
end
out=struct('mode',mode,'pair',pair,'fill',fill,'branch',branch,'x',X,'y',Y,'triangles',tri, ...
    'inertia',Q,'alpha',alpha,'beta',beta,'volume',F*mesh.capacity, ...
    'valid',false(size(X)),'h',nan(count,1),'area',nan(count,1), ...
    'wetLength',nan(count,ns),'wetFraction',nan(count,ns),'sensitivity',nan(count,ns), ...
    'sensitivityLeft',nan(count,ns),'sensitivityRight',nan(count,ns),'activeCount',nan(count,1), ...
    'massCenter',nan(count,3),'status',{repmat({'Not evaluated'},count,1)}, ...
    'cancelled',false,'capacity',mesh.capacity,'fullCenter',c.massCenter(end,:));
for j=1:count
    if ~progress(j-1,count), out.cancelled=true; return; end
    k=indices(j);
    if k>result.completedPairs, out.status{j}='Direction not calibrated'; continue; end
    c=result.curves(k); target=out.volume(j);
    try
        % Reuse a unique exactly matching sample, especially sensor events.
        % A repeated-volume plateau is not a unique plane.
        exact=find(c.volume==target);
        if target==0||target==mesh.capacity
            if target==0, q=1; else, q=numel(c.volume); end
            h=c.h(q); area=0; G=c.massCenter(q,:);
            wet=c.wetLength(q,:); frac=c.wetFraction(q,:);
            KL=c.sensitivityLeft(q,:); KR=c.sensitivityRight(q,:);
        elseif numel(exact)==1
            q=exact(1); h=c.h(q); area=c.area(q); G=c.massCenter(q,:);
            wet=c.wetLength(q,:); frac=c.wetFraction(q,:);
            KL=c.sensitivityLeft(q,:); KR=c.sensitivityRight(q,:);
        else
            if numel(exact)>1
                error('tankCalibrationPlotGrid:Ambiguous','Repeated volume: no unique sampled plane.');
            end
            sol=meshLevel(mesh,c.n,target);
            if ~sol.converged, error('tankCalibrationPlotGrid:Level','No regular converged level.'); end
            h=sol.h; area=sol.area; G=meshMassCenter(mesh,c.n,h).';
            r=readTankSensors(sensors,c.n,h,'plane');
            wet=[r.wetLength]; frac=[r.wetFraction];
            [KL,KR]=calibrationSensitivityLimits(mesh,c.n,h,target,area,sensors,wet);
        end
        K=KR; left=isnan(KR); K(left)=KL(left);
        if ~isfinite(h)||~isfinite(area)||any(~isfinite(wet))||any(~isfinite(frac))|| ...
                any(isnan(K))||(target>0&&any(~isfinite(G)))
            error('tankCalibrationPlotGrid:Data','Invalid calculated value.');
        end
        out.h(j)=h; out.area(j)=area; out.massCenter(j,:)=G;
        out.wetLength(j,:)=wet; out.wetFraction(j,:)=frac;
        out.sensitivity(j,:)=K; out.sensitivityLeft(j,:)=KL; out.sensitivityRight(j,:)=KR;
        out.activeCount(j)=sum(isfinite(K)&K>0);
        out.valid(j)=true; out.status{j}='OK';
    catch err
        out.status{j}=err.message;
    end
end
end
