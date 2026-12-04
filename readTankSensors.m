function readings = readTankSensors(sensors,n,h,state)
% READTANKSENSORS Ideal linear level-sensor readings from validated sensors.
% sensors must be the current result of prepareTankSensors.
% state: 'plane', 'empty', 'full', 'unavailable', or 'disabled'.
% Empty/full states have no physical free surface; t, point and distance
% from start remain NaN. Invalid sensor geometry takes precedence.
% The coplanar convention is inherited from planeSegment (closed wet side).
if ~any(strcmp(state,{'plane','empty','full','unavailable','disabled'}))
    error('readTankSensors:State','Unknown liquid state.');
end
base=struct('status','','detail','','length',NaN,'wetLength',NaN, ...
    'dryLength',NaN,'wetFraction',NaN,'wetInterval',[NaN NaN], ...
    't',NaN,'point',nan(3,1),'distanceFromStart',NaN,'depths',nan(2,1));
readings=repmat(base,size(sensors));
for i=1:numel(sensors)
    s=sensors(i); r=base; r.length=s.length;
    if ~s.valid
        r.status=s.status; r.detail=s.detail;
    elseif strcmp(state,'plane')
        try
            p=planeSegment(n,h,s.p0,s.p1);
            names={'status','length','wetLength','dryLength','wetFraction', ...
                'wetInterval','t','point','distanceFromStart','depths'};
            for k=1:numel(names), r.(names{k})=p.(names{k}); end
        catch err
            r.status='reading error'; r.detail=err.message;
        end
    elseif strcmp(state,'empty')
        r.status='empty'; r.wetLength=0; r.dryLength=s.length; r.wetFraction=0;
    elseif strcmp(state,'full')
        r.status='full'; r.wetLength=s.length; r.dryLength=0; r.wetFraction=1;
        r.wetInterval=[0 1];
    else
        r.status=state;
    end
    readings(i)=r;
end
end
