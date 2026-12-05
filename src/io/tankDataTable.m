function T=tankDataTable(varargin)
% MATLAB table, or a scalar struct of named columns in GNU Octave.
% The final arguments are 'VariableNames' and a cell array of column names.
% No table package or shadowing of MATLAB built-ins is needed.
if exist('OCTAVE_VERSION','builtin')==0
    T=table(varargin{:}); return;
end
names=varargin{end}; columns=varargin(1:end-2);
assert(numel(names)==numel(columns));
T=struct();
for k=1:numel(names), T.(names{k})=columns{k}; end
T.Properties=struct('VariableNames',{names});
end
