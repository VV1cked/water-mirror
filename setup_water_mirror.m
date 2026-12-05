function root=setup_water_mirror(includeTests)
% Register the project functions in the current MATLAB or Octave session.
% setup_water_mirror(true) also registers the standalone regression tests.
% No savepath, global startup file or working-directory change.
if nargin<1, includeTests=false; end
if ~(isscalar(includeTests)&&(islogical(includeTests)||isnumeric(includeTests))&&isreal(includeTests)&&any(includeTests==[0 1]))
    error('setup_water_mirror:Tests','includeTests must be true or false.');
end
root=fileparts(mfilename('fullpath'));
folders={'geometry','attitude','sensors','calibration','io','ui'};
source=cellfun(@(s)fullfile(root,'src',s),folders,'UniformOutput',false);
paths=[{root},source,{fullfile(root,'examples')}];
if includeTests, paths{end+1}=fullfile(root,'tests'); end
for k=1:numel(paths)
    if exist(paths{k},'dir')~=7, error('setup_water_mirror:Layout','Missing project directory: %s',paths{k}); end
end
addpath(paths{:},'-begin');
end
