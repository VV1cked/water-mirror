function varargout = demo_waterMirror(varargin)
% Compatibility entry point. Use run_water_mirror for new calls.
if nargout==0
    run_water_mirror(varargin{:});
else
    [varargout{1:nargout}]=run_water_mirror(varargin{:});
end
end
