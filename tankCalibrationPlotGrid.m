function out=tankCalibrationPlotGrid(result,mode,pair,fill,progress)
% Plot grid for alpha, beta, V-alpha, V-beta or alpha-beta.
% mode 2..6 matches Plot axes. Only completed angle pairs are evaluated.
% V is normalized fill [0,1]. All stored numerical values are SI.
if nargin<5||isempty(progress), progress=@(~,~)true; end
validateattributes(mode,{'numeric'},{'scalar','integer','>=',2,'<=',6});
validateattributes(fill,{'numeric'},{'real','finite','scalar','>=',0,'<=',1});
validateattributes(pair,{'numeric'},{'scalar','integer','>=',1,'<=',numel(result.curves)});
mesh=prepareTankMesh(result.vertices,result.faces);
sensors=prepareTankSensors(mesh,result.sensorXYZ);
if any(~[sensors.valid]), error('tankCalibrationPlotGrid:Sensors','Invalid sensor snapshot.'); end
ns=numel(sensors); a=result.alphaDeg(:); b=result.betaDeg(:);
c=result.curves(pair); aa=c.alphaDeg; bb=c.betaDeg;
switch mode
 case 2, x=a; y=bb; fixedFill=fill;
 case 3, x=b; y=aa; fixedFill=fill;
 case 4, x=linspace(0,1,result.nLevels).'; y=a; fixedFill=NaN;
 case 5, x=linspace(0,1,result.nLevels).'; y=b; fixedFill=NaN;
 case 6, x=a; y=b; fixedFill=fill;
end
if mode<=3, y=0; end
[X,Y]=meshgrid(x,y); count=numel(X);
if count>200000||count*ns>2000000
    error('tankCalibrationPlotGrid:Size','Too many plot points. Reduce calibration grid.');
end
switch mode
 case 2, A=X; B=bb+zeros(size(X)); F=fixedFill+zeros(size(X));
 case 3, A=aa+zeros(size(X)); B=X; F=fixedFill+zeros(size(X));
 case 4, A=Y; B=bb+zeros(size(X)); F=X;
 case 5, A=aa+zeros(size(X)); B=Y; F=X;
 case 6, A=X; B=Y; F=fixedFill+zeros(size(X));
end
out=struct('mode',mode,'pair',pair,'fill',fill,'x',X,'y',Y,'alpha',A,'beta',B, ...
    'volume',F*mesh.capacity,'valid',false(size(X)),'h',nan(count,1), ...
    'area',nan(count,1),'wetLength',nan(count,ns),'wetFraction',nan(count,ns), ...
    'sensitivity',nan(count,ns),'sensitivityLeft',nan(count,ns),'sensitivityRight',nan(count,ns), ...
    'activeCount',nan(count,1),'massCenter',nan(count,3),'status',{repmat({'Not evaluated'},count,1)}, ...
    'cancelled',false,'capacity',mesh.capacity,'fullCenter',c.massCenter(end,:));
% Map the requested angle grid to completed curves once. No extrapolation
% across a missing angle pair, including a cancelled calibration.
lookup=zeros(numel(a),numel(b));
for k=1:numel(result.curves)
    [~,ia]=ismember(result.curves(k).alphaDeg,a);
    [~,ib]=ismember(result.curves(k).betaDeg,b);
    lookup(ia,ib)=k;
end
[~,ia]=ismember(A(:),a); [~,ib]=ismember(B(:),b);
for j=1:count
    if ~progress(j-1,count), out.cancelled=true; return; end
    k=lookup(ia(j),ib(j));
    if k==0, out.status{j}='Angle not calibrated'; continue; end
    c=result.curves(k); target=out.volume(j);
    try
        % Reuse a unique exactly matching sample, especially sensor events.
        % A repeated-volume plateau is not a unique plane.
        exact=find(c.volume==target);
        if numel(exact)==1
            q=exact(1); h=c.h(q); area=c.area(q); G=c.massCenter(q,:);
            wet=c.wetLength(q,:); frac=c.wetFraction(q,:);
            KL=c.sensitivityLeft(q,:); KR=c.sensitivityRight(q,:);
        elseif target==0||target==mesh.capacity
            if target==0, q=1; else, q=numel(c.volume); end
            h=c.h(q); area=0; G=c.massCenter(q,:);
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
