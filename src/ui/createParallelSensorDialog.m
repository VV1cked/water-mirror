function [f,readResult]=createParallelSensorDialog(parent,mesh,starts,direction,lengths,unitMode)
% Numeric batch editor. Values shown in the current display length units;
% the accepted result is validated atomically and returned in SI.
u=tankDisplayUnits(unitMode); count=size(starts,1);
common=isscalar(lengths);
if common, lengths=repmat(lengths,count,1); end
rows=[starts*u.length,lengths(:)*u.length]; selected=[]; rendering=false;
xyz=[]; prepared=[]; accepted=false;
f=figure('Name','Add parallel sensors','NumberTitle','off','MenuBar','none', ...
    'ToolBar','none','WindowStyle','modal','Resize','off', ...
    'Position',[100 100 760 520],'Color',get(parent,'Color'), ...
    'Tag','ParallelSensorsDialog','CloseRequestFcn',@cancel, ...
    'WindowKeyPressFcn',@keyPress);
movegui(f,'center');
label([.04 .94 .92 .04],['Start coordinates and lengths in ' u.lengthName '. One row per sensor.']);
panel=uipanel(f,'Title','Common direction (normalized automatically)', ...
    'Units','normalized','Position',[.04 .80 .92 .13]);
names={'dx','dy','dz'}; directionControls=cell(1,3);
for k=1:3
    uicontrol(panel,'Style','text','Units','normalized', ...
        'Position',[.02+(k-1)*.32 .25 .07 .38],'String',names{k});
    field=uicontrol(panel,'Style','edit','Units','normalized', ...
        'Position',[.10+(k-1)*.32 .22 .20 .48], ...
        'String',sprintf('%.15g',direction(k)),'BackgroundColor','w', ...
        'Tag',['ParallelDirection' names{k}]);
    directionControls{k}=field;
end
commonToggle=uicontrol(f,'Style','checkbox','Units','normalized', ...
    'Position',[.04 .72 .40 .06],'String','Use one common length','Value',common, ...
    'Callback',@changeLengthMode,'Tag','ParallelCommonLengthMode');
commonLength=uicontrol(f,'Style','edit','Units','normalized', ...
    'Position',[.46 .73 .22 .05],'String',sprintf('%.15g',rows(1,4)), ...
    'BackgroundColor','w','Callback',@changeCommonLength,'Tag','ParallelCommonLength');
label([.70 .72 .25 .06],['Length, ' u.lengthName]);
tableView=tankTable(f,'Units','normalized','Position',[.04 .24 .92 .46], ...
    'ColumnName',{['X0, ' u.lengthName],['Y0, ' u.lengthName], ...
                  ['Z0, ' u.lengthName],['Length, ' u.lengthName]}, ...
    'ColumnFormat',{'numeric','numeric','numeric','numeric'}, ...
    'ColumnWidth',{160 160 160 160},'CellEditCallback',@editCell, ...
    'CellSelectionCallback',@selectRow,'Tag','ParallelSensorRows');
uicontrol(f,'Style','pushbutton','Units','normalized','Position',[.04 .16 .20 .055], ...
    'String','Add row','Callback',@addRow,'Tag','ParallelAddRow');
duplicate=uicontrol(f,'Style','pushbutton','Units','normalized','Position',[.27 .16 .28 .055], ...
    'String','Duplicate selected','Callback',@duplicateRow,'Tag','ParallelDuplicateRow');
remove=uicontrol(f,'Style','pushbutton','Units','normalized','Position',[.58 .16 .24 .055], ...
    'String','Delete selected','Callback',@deleteRow,'Tag','ParallelDeleteRow');
status=uicontrol(f,'Style','text','Units','normalized','Position',[.04 .035 .59 .105], ...
    'HorizontalAlignment','left','Tag','ParallelSensorStatus');
uicontrol(f,'Style','pushbutton','Units','normalized','Position',[.65 .055 .14 .065], ...
    'String','Add sensors','Callback',@submit,'Tag','ParallelAccept');
uicontrol(f,'Style','pushbutton','Units','normalized','Position',[.81 .055 .14 .065], ...
    'String','Cancel','Callback',@cancel,'Tag','ParallelCancel');
readResult=@capture;
renderRows();

function label(position,textValue)
    uicontrol(f,'Style','text','Units','normalized','Position',position, ...
        'String',textValue,'HorizontalAlignment','left');
end
function refreshSelection()
    enabled='off'; if ~isempty(selected), enabled='on'; end
    set([duplicate remove],'Enable',enabled);
end
function renderRows()
    rendering=true;
    displayRows=rows;
    if get(commonToggle,'Value'), displayRows(:,4)=numericValue(get(commonLength,'String')); end
    cells=num2cell(displayRows); cells(isnan(displayRows))={''};
    set(tableView,'Data',cells,'RowName',arrayfun(@num2str,(1:size(rows,1)).','UniformOutput',false), ...
        'ColumnEditable',[true true true ~logical(get(commonToggle,'Value'))]);
    if get(commonToggle,'Value'), enabled='on'; else, enabled='off'; end
    set(commonLength,'Enable',enabled);
    refreshSelection(); rendering=false;
    set(status,'String','Edit individual cells. Select a row to duplicate or delete.');
end
function selectRow(~,event)
    if rendering, return; end
    if isempty(event.Indices), selected=[]; else, selected=event.Indices(1,1); end
    refreshSelection();
end
function editCell(~,event)
    if isempty(event.Indices), return; end
    row=event.Indices(1); column=event.Indices(2);
    if column==4 && get(commonToggle,'Value'), renderRows(); return; end
    value=event.NewData;
    if isfield(event,'EditData'), value=event.EditData; end
    converted=numericValue(value);
    blank=isempty(value)||(ischar(value)&&isempty(strtrim(value)));
    if ~isfinite(converted) && ~blank
        renderRows(); set(status,'String',sprintf('Row %d: enter one finite number per cell.',row)); return;
    end
    rows(row,column)=converted; selected=row; refreshSelection();
    if ischar(value)&&~isempty(strfind(value,',')), renderRows(); end
    set(status,'String','Values updated. Add sensors validates the entire batch.');
end
function changeLengthMode(~,~)
    % Retain individual lengths while the common-length mode is active.
    renderRows();
end
function changeCommonLength(~,~)
    renderRows();
    value=numericValue(get(commonLength,'String'));
    if ~isfinite(value)||value<=0, set(status,'String','Common length must be a positive finite number.'); end
end
function addRow(~,~)
    lengthValue=numericValue(get(commonLength,'String'));
    rows(end+1,:)=[NaN NaN NaN lengthValue]; selected=size(rows,1); renderRows();
end
function duplicateRow(~,~)
    if isempty(selected), return; end
    rows(end+1,:)=rows(selected,:); selected=size(rows,1); renderRows();
end
function deleteRow(~,~)
    if isempty(selected), return; end
    rows(selected,:)=[]; selected=[]; renderRows();
end
function submit(~,~)
    try
        dir=zeros(1,3);
        for j=1:3
            dir(j)=numericValue(get(directionControls{j},'String'));
            if ~isfinite(dir(j)), error('Direction %s: enter a finite number.',names{j}); end
        end
        if isempty(rows), error('Add at least one sensor row.'); end
        bad=find(any(~isfinite(rows(:,1:3)),2),1);
        if ~isempty(bad), error('Row %d: enter X0, Y0 and Z0.',bad); end
        len=rows(:,4);
        if get(commonToggle,'Value'), len=numericValue(get(commonLength,'String')); end
        bad=find(~isfinite(len)|len<=0,1);
        if ~isempty(bad)
            if get(commonToggle,'Value'), error('Common length must be a positive finite number.'); end
            error('Row %d: length must be a positive finite number.',bad);
        end
        [newXYZ,newSensors]=prepareParallelSensors(mesh,dir,rows(:,1:3)/u.length,len/u.length);
    catch err
        set(status,'String',err.message); return;
    end
    xyz=newXYZ; prepared=newSensors; accepted=true; delete(f);
end
function cancel(~,~)
    % Deletion also releases uiwait. Do not rely on the caller's onCleanup:
    % Octave can retain that cleanup in the application's nested workspace.
    accepted=false; delete(f);
end
function keyPress(~,event)
    if strcmp(event.Key,'escape'), cancel([],[]); end
end
function [coordinates,sensors,ok]=capture()
    coordinates=xyz; sensors=prepared; ok=accepted;
end
end

function value=numericValue(input)
if ischar(input), input=str2double(strrep(strtrim(input),',','.')); end
if isnumeric(input)&&isreal(input)&&isscalar(input)&&isfinite(input)
    value=double(input);
else
    value=NaN;
end
end
