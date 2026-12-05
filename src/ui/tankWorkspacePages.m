function [group,pages]=tankWorkspacePages(parent,titles,tags)
% Native MATLAB tabs; Octave uses panels selected by a workspace menu.
if exist('OCTAVE_VERSION','builtin')==0
    group=uitabgroup('Parent',parent,'Units','normalized','Position',[.015 .045 .97 .94],'Tag','WaterMirrorWorkspace');
    % MATLAB graphics handles cannot be assigned into a numeric array.
    pages=[];
    for k=1:numel(titles)
        page=uitab('Parent',group,'Title',titles{k},'Tag',tags{k});
        pages=[pages page]; %#ok<AGROW>
    end
else
    group=uipanel('Parent',parent,'Units','normalized','Position',[.015 .045 .97 .94], ...
        'BorderType','none','Tag','WaterMirrorWorkspace');
    pages=zeros(1,numel(titles));
    for k=1:numel(titles)
        pages(k)=uipanel('Parent',group,'Units','normalized','Position',[0 0 1 .95], ...
            'BorderType','none','Visible','off','Tag',tags{k});
    end
    selector=uicontrol(group,'Style','popupmenu','Units','normalized','Position',[.01 .955 .40 .04], ...
        'String',titles,'Tag','WaterMirrorWorkspaceSelector', ...
        'Callback',@(s,e)tankWorkspaceTab(group,pages(get(s,'Value'))));
    setappdata(group,'WorkspacePages',pages); setappdata(group,'WorkspaceSelector',selector);
    tankWorkspaceTab(group,pages(1));
end
end
