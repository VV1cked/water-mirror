function [xyz,sensors] = prepareParallelSensors(mesh,direction,starts,lengths)
% Batch entry for sensors with a common direction. Starts and lengths
% are in metres; the direction is normalized, not used as a scale.
validateattributes(direction,{'numeric'},{'real','finite','numel',3});
validateattributes(starts,{'numeric'},{'real','finite','2d','ncols',3,'nonempty'});
validateattributes(lengths,{'numeric'},{'real','finite','positive','vector','nonempty'});
direction=double(direction(:)).';
m=max(abs(direction));
if m==0, error('prepareParallelSensors:Direction','Direction must be nonzero.'); end
direction=direction/m; direction=direction/norm(direction);
starts=double(starts); lengths=double(lengths(:));
if isscalar(lengths), lengths=repmat(lengths,size(starts,1),1); end
if numel(lengths)~=size(starts,1)
    error('prepareParallelSensors:Lengths','Enter one common length or one length per start point.');
end
ends=starts+lengths*direction;
if any(~isfinite(ends(:))), error('prepareParallelSensors:Endpoints','Nonfinite endpoint.'); end
xyz=[starts ends]; sensors=prepareTankSensors(mesh,xyz);
bad=find(~[sensors.valid],1);
if ~isempty(bad)
    error('prepareParallelSensors:InvalidSensor','Row %d: %s (%s). No sensors were added.', ...
        bad,sensors(bad).status,sensors(bad).detail);
end
end
