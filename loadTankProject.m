function [project,mesh,sensors] = loadTankProject(filename)
% Load only the named project variable from a trusted local MAT file.
data=load(filename,'project','-mat');
if ~isfield(data,'project')
    error('loadTankProject:Format','Not a water-mirror project (missing project variable).');
end
[project,mesh,sensors]=validateTankProject(data.project);
end
