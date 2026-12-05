function test_parallelSensorDialog
% Exercise numeric editing and atomic acceptance through real Qt callbacks.
old=get(0,'DefaultFigureVisible');
restore=onCleanup(@()set(0,'DefaultFigureVisible',old)); %#ok<NASGU>
set(0,'DefaultFigureVisible','off');
parent=figure('Visible','off');
parentCleanup=onCleanup(@()delete(parent)); %#ok<NASGU>
mesh=steppedTankMesh; starts=[.5 .4 .1;.7 .4 .2];
[f,read]=createParallelSensorDialog(parent,mesh,starts,[0 0 5],[.2;.3],3);
dialogCleanup=onCleanup(@()deleteIfValid(f)); %#ok<NASGU>
table=findall(f,'Tag','ParallelSensorRows');
data=get(table,'Data'); assert(isequal(cell2mat(data),[starts*1000,[200;300]]));
assert(isequal(get(table,'ColumnEditable'),[true true true true]));
% Common-length mode preserves individual lengths when toggled back.
toggle=findall(f,'Tag','ParallelCommonLengthMode');
set(toggle,'Value',1); invoke(toggle,'Callback',[]);
lengthField=findall(f,'Tag','ParallelCommonLength');
set(lengthField,'String','250'); invoke(lengthField,'Callback',[]);
data=get(table,'Data'); assert(isequal(cell2mat(data(:,4)),[250;250]));
set(toggle,'Value',0); invoke(toggle,'Callback',[]);
data=get(table,'Data'); assert(isequal(cell2mat(data(:,4)),[200;300]));
% Row operations preserve drafts; incomplete rows cannot be accepted.
invoke(findall(f,'Tag','ParallelAddRow'),'Callback',[]);
data=get(table,'Data'); assert(size(data,1)==3&&isempty(data{3,1}));
accept=findall(f,'Tag','ParallelAccept'); invoke(accept,'Callback',[]);
[x,s,ok]=read(); assert(~ok&&isempty(x)&&isempty(s)&&isgraphics(f));
status=findall(f,'Tag','ParallelSensorStatus');
assert(~isempty(strfind(get(status,'String'),'Row 3')));
invoke(findall(f,'Tag','ParallelDeleteRow'),'Callback',[]);
invoke(table,'CellSelectionCallback',struct('Indices',[2 1]));
invoke(findall(f,'Tag','ParallelDuplicateRow'),'Callback',[]);
data=get(table,'Data'); assert(isequal(data(2,:),data(3,:)));
invoke(findall(f,'Tag','ParallelDeleteRow'),'Callback',[]);
% An invalid cell restores its old number. Comma decimals are canonicalized.
edit(table,1,1,'bad');
data=get(table,'Data'); assert(data{1,1}==500);
edit(table,1,1,'550,5');
data=get(table,'Data'); assert(data{1,1}==550.5);
% Reject an outside segment atomically, retaining both editable rows.
edit(table,2,1,'3000'); invoke(accept,'Callback',[]);
[x,s,ok]=read(); assert(~ok&&isempty(x)&&isempty(s));
assert(size(get(table,'Data'),1)==2);
edit(table,2,1,'700');
set(findall(f,'Tag','ParallelDirectiondz'),'String','0');
invoke(accept,'Callback',[]); [~,~,ok]=read(); assert(~ok);
set(findall(f,'Tag','ParallelDirectiondz'),'String','5');
edit(table,2,4,'0'); invoke(accept,'Callback',[]);
[~,~,ok]=read(); assert(~ok);
edit(table,2,4,'300'); invoke(accept,'Callback',[]);
[x,s,ok]=read();
assert(ok&&all([s.valid])&&size(x,1)==2);
assert(~isgraphics(f));
assert(abs(x(1,1)-.5505)<1e-12&&max(abs(x(:,6)-[.3;.5]))<1e-12);
% Metre inputs and common lengths use the same SI result contract.
[g,readCommon]=createParallelSensorDialog(parent,mesh,starts,[0 0 1],.4,1);
commonCleanup=onCleanup(@()deleteIfValid(g)); %#ok<NASGU>
invoke(findall(g,'Tag','ParallelAccept'),'Callback',[]);
[x,~,ok]=readCommon(); assert(ok&&max(abs(x(:,6)-[.5;.6]))<1e-12);
assert(~isgraphics(g));
% Deleting every row is recoverable; cancellation never accepts a batch.
[h,readCancel]=createParallelSensorDialog(parent,mesh,starts(1,:),[0 0 1],.4,1);
cancelCleanup=onCleanup(@()deleteIfValid(h)); %#ok<NASGU>
t=findall(h,'Tag','ParallelSensorRows');
invoke(t,'CellSelectionCallback',struct('Indices',[1 1]));
invoke(findall(h,'Tag','ParallelDeleteRow'),'Callback',[]);
invoke(findall(h,'Tag','ParallelAccept'),'Callback',[]);
[~,~,ok]=readCancel(); assert(~ok);
invoke(findall(h,'Tag','ParallelAddRow'),'Callback',[]);
assert(size(get(t,'Data'),1)==1);
invoke(findall(h,'Tag','ParallelCancel'),'Callback',[]);
[x,s,ok]=readCancel(); assert(~ok&&isempty(x)&&isempty(s));
assert(~isgraphics(h));
% Closing the window and Escape must delete it, independently of the caller.
for mode=1:2
    clear closeCleanup;
    [d,readClosed]=createParallelSensorDialog(parent,mesh,starts,[0 0 1],.4,1);
    closeCleanup=onCleanup(@()deleteIfValid(d)); %#ok<NASGU>
    if mode==1
        close(d);
    else
        invoke(d,'WindowKeyPressFcn',struct('Key','escape'));
    end
    assert(~isgraphics(d));
    [x,s,ok]=readClosed(); assert(~ok&&isempty(x)&&isempty(s));
end
disp('Parallel sensor dialog tests passed.');
end

function deleteIfValid(fig)
if isgraphics(fig), delete(fig); end
end

function invoke(control,property,event)
callback=get(control,property); callback(control,event);
end

function edit(table,row,column,value)
invoke(table,'CellEditCallback',struct('Indices',[row column], ...
    'NewData',str2double(value),'EditData',value));
end
