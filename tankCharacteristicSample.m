function q=tankCharacteristicSample(mesh,sensors,n,V,fullCenter,needSensitivity,approxH)
% Evaluate the snapshot geometry directly, including exact endpoint states.
if nargin<6, needSensitivity=true; end
if nargin<7, approxH=[]; end
q=struct('valid',true,'h',NaN,'area',0,'wetLength',[],'wetFraction',[], ...
    'sensitivity',[],'sensitivityLeft',[],'sensitivityRight',[],'activeCount',0, ...
    'massCenter',nan(1,3),'fullCenter',fullCenter);
validateattributes(V,{'numeric'},{'real','finite','scalar','>=',0,'<=',mesh.capacity});
if V==0
    q.h=min(mesh.Q*n)+mesh.anchor*n; state='empty';
elseif V==mesh.capacity
    q.h=max(mesh.Q*n)+mesh.anchor*n; state='full'; q.massCenter=fullCenter;
else
    if isempty(approxH)
        sol=meshLevel(mesh,n,V);
        if ~sol.converged, error('No regular converged level.'); end
        q.h=sol.h; q.area=sol.area;
    else
        q.h=approxH; [~,q.area]=meshSection(mesh,n,q.h);
    end
    q.massCenter=meshMassCenter(mesh,n,q.h).'; state='plane';
end
r=readTankSensors(sensors,n,q.h,state);
q.wetLength=[r.wetLength]; q.wetFraction=[r.wetFraction];
if ~needSensitivity, return; end
[KL,KR]=calibrationSensitivityLimits(mesh,n,q.h,V,q.area,sensors,q.wetLength);
q.sensitivityLeft=KL; q.sensitivityRight=KR;
K=KR; K(isnan(K))=KL(isnan(K)); q.sensitivity=K;
q.activeCount=sum(isfinite(K)&K>0);
end
