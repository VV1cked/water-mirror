function out=tankAngularSlice(result,fill,progress)
% Evaluate the same actual volume for each completed calibration angle.
% No interpolation in h, volume, angles or sensor readings. Uses the
% immutable calibration snapshot, not the current interactive tank.
if nargin<3||isempty(progress), progress=@(~,~)true; end
validateattributes(fill,{'numeric'},{'real','finite','scalar','>=',0,'<=',1});
mesh=prepareTankMesh(result.vertices,result.faces);
sensors=prepareTankSensors(mesh,result.sensorXYZ);
if any(~[sensors.valid]), error('tankAngularSlice:Sensors','Invalid calibration sensor snapshot.'); end
target=fill*mesh.capacity; ns=numel(sensors); total=numel(result.curves);
template=struct('alphaDeg',0,'betaDeg',0,'h',NaN,'residual',NaN, ...
    'massCenter',nan(1,3),'wetFraction',nan(1,ns),'valid',false,'status','');
out=struct('fill',fill,'targetVolume',target,'total',total,'cancelled',false,'rows',repmat(template,0,1));
for k=1:total
    if ~progress(k-1,total), out.cancelled=true; return; end
    c=result.curves(k); row=template;
    row.alphaDeg=c.alphaDeg; row.betaDeg=c.betaDeg;
    try
        if target==0
            state='empty'; g=nan(3,1); row.residual=0;
        elseif target==mesh.capacity
            state='full'; g=meshMassCenter(mesh,c.n,max(mesh.Q*c.n)+mesh.anchor*c.n+mesh.scale);
            row.residual=0;
        else
            sol=meshLevel(mesh,c.n,target);
            row.residual=sol.volume-target;
            if ~sol.converged
                error('tankAngularSlice:Level','No regular converged level for requested volume.');
            end
            state='plane'; row.h=sol.h; g=meshMassCenter(mesh,c.n,sol.h);
        end
        r=readTankSensors(sensors,c.n,row.h,state);
        wet=[r.wetFraction];
        if any(~isfinite(wet))||(target>0&&any(~isfinite(g)))
            error('tankAngularSlice:Reading','Invalid mass center or sensor reading.');
        end
        row.wetFraction=wet; row.massCenter=g(:).'; row.valid=true; row.status='OK';
    catch err
        row.status=err.message;
    end
    out.rows(end+1,1)=row;
end
end
