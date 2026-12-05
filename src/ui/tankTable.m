function t=tankTable(varargin)
% Keep complete values in Data; let the widget elide them at paint time.
t=uitable(varargin{:});
initializing=true;
nativeTable=false;
selection=get(t,'CellSelectionCallback');
set(t,'CellSelectionCallback',@selectCell);
if exist('OCTAVE_VERSION','builtin')
    addlistener(t,'Data',@formatColumns);
else
    listener=addlistener(t,'Data','PostSet',@formatColumns);
    setappdata(t,'SingleLineTableFormatListener',listener);
end
formatColumns([],[]);
if exist('OCTAVE_VERSION','builtin')
    originalTip=get(t,'TooltipString');
    token=['water-mirror-' tempname];
    set(t,'TooltipString',token);
    drawnow;
    nativeTable=tankTableQt(token);
    if nativeTable
        % Keep the identity in a graphics property: Octave may rebuild the Qt
        % widget. The adapter supplies the real tooltip and hides this token.
        setappdata(t,'SingleLineTableQtToken',token);
    else
        set(t,'TooltipString',originalTip);
    end
end
initializing=false;

function formatColumns(~,~)
    formats=repmat({'long g'},1,size(get(t,'Data'),2));
    if ~isequal(get(t,'ColumnFormat'),formats), set(t,'ColumnFormat',formats); end
end
function selectCell(source,event)
    if initializing, return; end
    if ~isempty(event.Indices)
        data=get(t,'Data'); row=event.Indices(1,1); column=event.Indices(1,2);
        if row<=size(data,1)&&column<=size(data,2)
            if iscell(data), value=data{row,column}; else, value=data(row,column); end
            if isnumeric(value), value=num2str(value,17); end
            if ischar(value)
                setappdata(t,'SingleLineTableSelectedValue',value);
                if ~nativeTable, set(t,'TooltipString',value); end
            end
        end
    end
    if isa(selection,'function_handle')
        selection(source,event);
    elseif iscell(selection)&&~isempty(selection)
        feval(selection{1},source,event,selection{2:end});
    elseif ischar(selection)&&~isempty(selection)
        evalin('base',selection);
    end
end
end
