function saveTankProject(filename,project)
% Validate before touching destination. Write a temporary MAT in the same
% directory, then replace the destination only after successful serialization.
[project,~,~]=validateTankProject(project);
if exist(filename,'dir')==7, error('saveTankProject:Destination','Destination is a directory.'); end
folder=fileparts(filename); if isempty(folder), folder=pwd; end
tmp=[tempname(folder) '.mat'];
cleanup=onCleanup(@()removeTemp(tmp)); %#ok<NASGU>
save(tmp,'project','-v7');
[ok,msg]=movefile(tmp,filename,'f');
if ~ok, error('saveTankProject:Write','Cannot replace project file: %s',msg); end
end
function removeTemp(filename)
if exist(filename,'file')==2, delete(filename); end
end
