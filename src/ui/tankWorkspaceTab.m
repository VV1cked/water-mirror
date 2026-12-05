function page=tankWorkspaceTab(group,page)
% Get or select an application workspace on MATLAB and Octave.
if exist('OCTAVE_VERSION','builtin')==0
    if nargin>1, set(group,'SelectedTab',page); else, page=get(group,'SelectedTab'); end
    return;
end
pages=getappdata(group,'WorkspacePages'); selector=getappdata(group,'WorkspaceSelector');
if nargin<2, page=pages(get(selector,'Value')); return; end
index=find(pages==page,1); assert(~isempty(index));
set(pages,'Visible','off'); set(page,'Visible','on'); set(selector,'Value',index);
end
