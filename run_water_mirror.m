function f=run_water_mirror(varargin)
% Launch Water mirror from the repository root or MATLAB/Octave path.
% run_water_mirror
% run_water_mirror('tank.stl')
% run_water_mirror('project.mat')
setup_water_mirror();
f=waterMirrorApp(varargin{:});
end
