function sensors = prepareTankSensors(mesh,xyz)
% PREPARETANKSENSORS Validate rows [x0 y0 z0 x1 y1 z1] in tank coordinates.
% Reuse the returned array only for this mesh and these coordinates.
% Invalid/draft sensors are retained with a reason; never return readings.
validateattributes(xyz,{'numeric'},{'real','2d','ncols',6});
xyz=double(xyz);
base=struct('p0',nan(3,1),'p1',nan(3,1),'length',NaN, ...
    'valid',false,'status','incomplete','detail','','tOutside',NaN);
sensors=repmat(base,size(xyz,1),1);
for i=1:size(xyz,1)
    s=base; s.p0=xyz(i,1:3).'; s.p1=xyz(i,4:6).';
    if any(~isfinite(xyz(i,:)))
        s.detail='Enter six finite coordinates.';
    else
        s.length=norm(s.p1-s.p0);
        if ~isfinite(s.length) || s.length==0
            s.status='invalid length'; s.detail='Sensor must have positive finite length.';
        else
            try
                [s.valid,s.tOutside]=meshContainsSegment(mesh,s.p0,s.p1);
                if s.valid
                    s.status='valid';
                else
                    s.status='outside cavity';
                    s.detail=sprintf('Outside at t=%.6g',s.tOutside);
                end
            catch err
                s.status='geometry error'; s.detail=err.message;
            end
        end
    end
    sensors(i)=s;
end
end
