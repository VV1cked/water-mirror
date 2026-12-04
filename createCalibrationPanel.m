function [markChanged,projectIO] = createCalibrationPanel(page,getSnapshot,showModel,onChanged)
% CREATECALIBRATIONPANEL Classic MATLAB controls; no additional toolbox.
% getSnapshot returns the current mesh, sensor coordinates and IDs.
if nargin<3, showModel=[]; end
if nargin<4, onChanged=@()[]; end
result=[]; running=false; stopped=false; stale=false; selectedRow=[]; coverage=[];
settings=uipanel('Parent',page,'Title','Calibration settings','Units','normalized','Position',[.015 .02 .27 .96]);
uicontrol(settings,'Style','text','Units','normalized','Position',[.04 .91 .92 .07], ...
 'String','Angles (deg) and mirror sampling','HorizontalAlignment','left');
ranges=uitable(settings,'Units','normalized','Position',[.04 .70 .92 .20], ...
 'Data',[-30 30 15;-30 30 15],'RowName',{'alpha, deg','beta, deg'}, ...
 'ColumnName',{'Start','End','Step'},'ColumnEditable',true(1,3),'CellEditCallback',@settingsChanged);
uicontrol(settings,'Style','text','Units','normalized','Position',[.04 .63 .92 .055], ...
 'String','h samples / pair','HorizontalAlignment','left');
levels=uicontrol(settings,'Style','edit','Units','normalized','Position',[.04 .57 .92 .055],'String','51','Callback',@settingsChanged);
runButton=uicontrol(settings,'Style','pushbutton','Units','normalized','Position',[.04 .49 .59 .065], ...
 'String','Run calibration','Callback',@run);
stopButton=uicontrol(settings,'Style','pushbutton','Units','normalized','Position',[.66 .49 .30 .065], ...
 'String','Stop','Enable','off','Callback',@stop);
matButton=uicontrol(settings,'Style','pushbutton','Units','normalized','Position',[.04 .40 .45 .065], ...
 'String','Save MAT','Enable','off','Callback',@saveMat);
csvButton=uicontrol(settings,'Style','pushbutton','Units','normalized','Position',[.51 .40 .45 .065], ...
 'String','Save CSV','Enable','off','Callback',@saveCsv);
info=uicontrol(settings,'Style','text','Units','normalized','Position',[.04 .21 .92 .17], ...
 'String','Set angles and run. All sensors must be valid.','HorizontalAlignment','left');
pair=uicontrol(page,'Style','popupmenu','Units','normalized','Position',[.31 .92 .34 .055], ...
 'String',{'No data'},'Enable','off','Callback',@refresh);
metric=uicontrol(page,'Style','popupmenu','Units','normalized','Position',[.67 .92 .31 .055], ...
 'String',{'Wet fraction, %','Wet length, m','h(V), m','Sensitivity, m/m^3','Active sensors','Sensitivity left','Sensitivity right','Mass center XYZ','Mass center trajectory','Blind zones (intervals)','Blind fraction by angles','Mass center displacement','Mass center distance'},'Callback',@refresh);
plotAx=axes('Parent',page,'Units','normalized','Position',[.37 .43 .59 .43]);
grid(plotAx,'on');
tableView=uitable(page,'Units','normalized','Position',[.31 .025 .67 .31], ...
 'RowName',[],'Data',cell(0,0),'ColumnEditable',false,'CellSelectionCallback',@selectRow);
showButton=uicontrol(page,'Style','pushbutton','Units','normalized','Position',[.31 .345 .26 .055], ...
 'String','Show selected sample in Model','Enable','off','Callback',@openSample);
selectionInfo=uicontrol(page,'Style','text','Units','normalized','Position',[.58 .345 .40 .055], ...
 'HorizontalAlignment','left','String','Select a sample on the plot or in the table.');
markChanged=@invalidate;
projectIO=struct('capture',@captureState,'restore',@restoreState,'isRunning',@isRunning);

function settingsChanged(~,~)
 onChanged();
end
function tf=isRunning()
 tf=running;
end
function state=captureState()
 if running, error('Stop calibration before saving the project.'); end
 state=struct('ranges',get(ranges,'Data'),'levelsText',get(levels,'String'), ...
    'metric',get(metric,'Value'),'pair',get(pair,'Value'),'result',result,'stale',stale);
end
function restoreState(state)
 % Caller validates the complete project before changing live state.
 if running, error('Stop calibration before opening a project.'); end
 result=state.result; coverage=[]; stale=state.stale; stopped=false; clearSelection();
 set(ranges,'Data',state.ranges); set(levels,'String',state.levelsText);
 set(metric,'Value',state.metric);
 set(pair,'Value',1); set(tableView,'Data',cell(0,0),'ColumnName',{});
 colorbar(plotAx,'off'); legend(plotAx,'off'); cla(plotAx); grid(plotAx,'on');
 set([pair,matButton,csvButton],'Enable','off');
 if isempty(result)
    set(pair,'String',{'No data'});
    set(info,'String','Set angles and run. All sensors must be valid.');
 elseif result.completedPairs==0
    set(pair,'String',{'No completed pairs'}); showStatus();
 else
    names=cell(result.completedPairs,1);
    for k=1:numel(names)
        c=result.curves(k);
        names{k}=sprintf('alpha=%+.6g, beta=%+.6g deg',c.alphaDeg,c.betaDeg);
    end
    set(pair,'String',names,'Value',state.pair);
    set([pair,matButton,csvButton],'Enable','on');
    showStatus(); refresh([],[]);
 end
end

function selectRow(~,event)
 if running||isempty(result)||result.completedPairs==0, return; end
 if isempty(event.Indices), clearSelection(); return; end
 c=result.curves(get(pair,'Value')); j=event.Indices(1,1);
 m=get(metric,'Value');
 if m==11
    if j<=numel(result.curves), set(pair,'Value',j); set(metric,'Value',10); refresh([],[]); end
    return;
 end
 if m==10
    q=coverage(get(pair,'Value')).intervals;
    if j<1||j>size(q,1), return; end
    set(selectionInfo,'String',sprintf('Interval %.7g to %.7g m^3; open midpoint',q(j,1),q(j,2)));
 else
    if j<1||j>numel(c.volume), return; end
    chooseSample(j); return;
 end
 selectedRow=j;
 if ~stale&&~isempty(showModel), set(showButton,'Enable','on'); end
end
function chooseSample(j)
 c=result.curves(get(pair,'Value'));
 if j<1||j>numel(c.volume), return; end
 selectedRow=j;
 set(selectionInfo,'String',sprintf('Sample %d | V=%.7g m^3 | h=%.7g m',j,c.volume(j),c.h(j)));
 if ~stale&&~isempty(showModel), set(showButton,'Enable','on'); end
end
function pickSample(src,~)
 if running||isempty(result)||~strcmp(get(ancestor(page,'figure'),'SelectionType'),'normal'), return; end
 m=get(metric,'Value');
 if any(m==[9 10 11]), return; end
 c=result.curves(get(pair,'Value'));
 point=get(plotAx,'CurrentPoint');
 xx=get(src,'XData'); yy=get(src,'YData');
 xx=xx(:); yy=yy(:);
 % Select nearest plotted sample in normalized axis coordinates, not
 % nearest interpolated point. Ties at duplicate volumes use y distance.
 if numel(xx)~=numel(c.volume)||numel(yy)~=numel(xx), return; end
 xl=xlim(plotAx); yl=ylim(plotAx);
 d=((xx-point(1,1))/max(diff(xl),eps)).^2+((yy-point(1,2))/max(diff(yl),eps)).^2;
 d(~isfinite(d))=Inf; [best,j]=min(d);
 if isfinite(best), chooseSample(j); end
end
function clearSelection()
 selectedRow=[]; set(showButton,'Enable','off'); set(selectionInfo,'String','Select a sample on the plot or in the table.');
end
function openSample(~,~)
 if running||stale||isempty(selectedRow)||isempty(showModel), return; end
 [mesh,xyz,ids]=getSnapshot();
 if ~isequal(mesh.P,result.vertices)||~isequal(mesh.T,result.faces)|| ...
    ~isequal(xyz,result.sensorXYZ)||~isequal(ids,result.sensorIDs)
  invalidate(); return;
 end
 c=result.curves(get(pair,'Value'));
 if get(metric,'Value')==10
    q=coverage(get(pair,'Value')).intervals;
    volume=q(selectedRow,1)+(q(selectedRow,2)-q(selectedRow,1))/2;
 else
    volume=c.volume(selectedRow);
 end
 showModel(c.alphaDeg,c.betaDeg,volume);
end
function invalidate()
 if running || ~isempty(result)
    stale=true; clearSelection();
    if ~running, showStatus(); end
 end
end
function run(~,~)
 if running, return; end
 try
    r=get(ranges,'Data'); a=angleRange(r(1,:)); b=angleRange(r(2,:));
    count=str2double(get(levels,'String'));
    [mesh,xyz,ids]=getSnapshot();
    % Validate before replacing a previous result.
    validateattributes(count,{'numeric'},{'real','finite','scalar','integer','>=',2,'<=',2001});
    if isempty(ids), error('Add at least one valid sensor in Sensors.'); end
    if numel(a)*numel(b)*(count+2*numel(ids))>200000 || ...
       numel(a)*numel(b)*(count+2*numel(ids))*numel(ids)>2000000
        error('Too many samples. Reduce ranges or sample count.');
    end
    s=prepareTankSensors(mesh,xyz); bad=find(~[s.valid],1);
    if ~isempty(bad), error('S%d: %s. Fix or delete it before calibration.',ids(bad),s(bad).status); end
 catch err
    errordlg(err.message,'Calibration settings'); return;
 end
 running=true; stopped=false; stale=false; result=[]; coverage=[]; clearSelection();
 set([runButton,matButton,csvButton,pair,levels],'Enable','off');
 set(ranges,'ColumnEditable',false(1,3)); set(stopButton,'Enable','on');
 set(pair,'Value',1,'String',{'Calculating...'}); set(tableView,'Data',cell(0,0));
 colorbar(plotAx,'off'); legend(plotAx,'off'); cla(plotAx);
 cleanup=onCleanup(@finish); %#ok<NASGU>
 timer=tic; lastUpdate=-Inf;
 try
    result=calibrateTank(mesh,xyz,ids,a,b,count,@tick);
 catch err
    if ishandle(info), set(info,'String',['Calibration failed: ' err.message]); end
    fprintf(2,'Calibration failed: %s\n',err.message);
    return;
 end
 if ~ishandle(page), return; end
 if result.completedPairs>0
    names=cell(result.completedPairs,1);
    for k=1:numel(names)
        c=result.curves(k);
        names{k}=sprintf('alpha=%+.6g, beta=%+.6g deg',c.alphaDeg,c.betaDeg);
    end
    set(pair,'String',names,'Value',1);
 else
    set(pair,'String',{'No completed pairs'},'Value',1);
 end
 showStatus(); refresh([],[]);
 function keep=tick(done,total)
    keep=ishandle(page)&&~stopped;
    if ~keep, return; end
    elapsed=toc(timer);
    if elapsed-lastUpdate>=.15 || done==0
        set(info,'String',sprintf('Progress %.1f%% | %d/%d angle pairs | %.1f s', ...
            100*done/total,floor(done),total,elapsed));
        lastUpdate=elapsed;
        drawnow;
    end
    keep=ishandle(page)&&~stopped;
 end
end
function stop(~,~)
 stopped=true;
end
function finish()
 running=false;
 if ~ishandle(page), return; end
 set([runButton,levels],'Enable','on'); set(ranges,'ColumnEditable',true(1,3));
 set(stopButton,'Enable','off');
 if ~isempty(result)&&result.completedPairs>0
    set([pair,matButton,csvButton],'Enable','on');
 end
 onChanged();
end
function showStatus()
 if isempty(result), return; end
 if result.cancelled, status='Stopped'; else, status='Complete'; end
 msg=sprintf('%s: %d/%d angle pairs, %d levels, %.2f s.',status, ...
    result.completedPairs,result.totalPairs,result.sampleCount,result.seconds);
 if stale, msg=[msg sprintf('\nTank/sensors changed: showing previous snapshot.')]; end
 set(info,'String',msg);
end
function refresh(~,~)
 if isempty(result)||result.completedPairs==0||~ishandle(page), return; end
 clearSelection();
 c=result.curves(get(pair,'Value')); ids=result.sensorIDs; ns=numel(ids);
 colorbar(plotAx,'off'); legend(plotAx,'off'); cla(plotAx); hold(plotAx,'on');
 set(plotAx,'XLimMode','auto','YLimMode','auto','ZLimMode','auto');
 axis(plotAx,'normal'); view(plotAx,2); zlabel(plotAx,'');
 x=100*c.volume/result.capacity; m=get(metric,'Value');
 if m==10||m==11
    showCoverage(m); hold(plotAx,'off'); return;
 end
 if m==1
    y=100*c.wetFraction; ylabel(plotAx,'Wet, %');
 elseif m==2
    y=c.wetLength; ylabel(plotAx,'Wet length, m');
 elseif m==3
    y=c.h; ylabel(plotAx,'h, m');
 elseif m==4
    y=c.sensitivity; ylabel(plotAx,'dL/dV, m/m^3');
 elseif m==6
    y=c.sensitivityLeft; ylabel(plotAx,'Left dL/dV, m/m^3');
 elseif m==7
    y=c.sensitivityRight; ylabel(plotAx,'Right dL/dV, m/m^3');
 elseif m==8
    y=c.massCenter; ylabel(plotAx,'Mass center, m');
 elseif m==9
    y=c.massCenter;
 elseif m==12||m==13
    motion=tankMassCenterMotion(c);
    if m==12, y=motion.delta; ylabel(plotAx,'G - G(full), m');
    else, y=motion.distance; ylabel(plotAx,'Distance from G(full), m'); end
 else
    y=c.activeCount; ylabel(plotAx,'Active sensors');
 end
 % Samples, not a fitted model. Lines only guide the eye.
 if m==8||m==12
    lines=plot(plotAx,x,y,'.-');
    if m==8, legend(plotAx,{'Gx','Gy','Gz'},'Location','best');
    else, legend(plotAx,{'dGx','dGy','dGz'},'Location','best'); end
    set(lines,'ButtonDownFcn',@pickSample);
 elseif m==9
    patch('Parent',plotAx,'Vertices',result.vertices,'Faces',result.faces, ...
        'FaceColor',[.7 .7 .7],'FaceAlpha',.08,'EdgeColor','none');
    plot3(plotAx,y(:,1),y(:,2),y(:,3),'.-','LineWidth',1.5);
    xlabel(plotAx,'Gx, m'); ylabel(plotAx,'Gy, m'); zlabel(plotAx,'Gz, m');
    axis(plotAx,'equal'); view(plotAx,3);
 elseif any(m==[1 2 4 6 7])
    % Infinite limits remain in the table/export, not on finite axes.
    y(isinf(y))=NaN;
    lines=plot(plotAx,x,y,'.-'); set(lines,'ButtonDownFcn',@pickSample); names=arrayfun(@(k)sprintf('S%d',k),ids,'UniformOutput',false);
    legend(plotAx,names,'Location','best');
 else
    lines=plot(plotAx,x,y,'.-'); set(lines,'ButtonDownFcn',@pickSample);
 end
 if m~=9, xlabel(plotAx,'Tank fill, %'); xlim(plotAx,[0 100]); end
 grid(plotAx,'on');
 if m==1, ylim(plotAx,[0 100]); end
 if m==12||m==13
    title(plotAx,sprintf('alpha=%+.4g beta=%+.4g | max sampled shift %.5g m',c.alphaDeg,c.betaDeg,motion.maxDistance));
 else
    title(plotAx,sprintf('alpha=%+.4g, beta=%+.4g deg',c.alphaDeg,c.betaDeg));
 end
 hold(plotAx,'off');
 % Display both one-sided limits and label absent sides.
 if m==12||m==13
    columns={'V, m^3','Fill, %','dGx, m','dGy, m','dGz, m','Distance, m'};
    data=num2cell([c.volume,x,motion.delta,motion.distance]);
    for j=find(c.volume==0).', data(j,3:6)=repmat({'N/A: empty'},1,4); end
    set(selectionInfo,'String',sprintf('Sampled spans X/Y/Z: %.4g / %.4g / %.4g m',motion.span));
 else
    [columns,data]=calibrationTableData(c,result.capacity,ids);
 end
 set(tableView,'ColumnName',columns,'Data',data);
end
function showCoverage(m)
 if isempty(coverage), coverage=tankCalibrationCoverage(result); end
 if m==10
    q=coverage(get(pair,'Value')); rows=q.intervals;
    edges=100*[rows(:,1);rows(end,2)]/result.capacity;
    stairs(plotAx,edges,[rows(:,3);rows(end,3)],'LineWidth',1.8);
    blind=rows(rows(:,3)==0,1:2);
    if ~isempty(blind)
        xx=[100*blind(:,1)/result.capacity,100*blind(:,2)/result.capacity,nan(size(blind,1),1)].';
        yy=[zeros(size(blind)),nan(size(blind,1),1)].';
        plot(plotAx,xx(:),yy(:),'r-','LineWidth',4);
    end
    xlabel(plotAx,'Tank fill, %'); ylabel(plotAx,'Responsive sensors');
    xlim(plotAx,[0 100]); ylim(plotAx,[-.2 max(1,numel(result.sensorIDs))+.2]);
    title(plotAx,sprintf('Blind %.2f%% | largest %.6g m^3',q.blindPercent,q.largestBlindVolume));
    set(tableView,'ColumnName',{'V start, m^3','V end, m^3','Start, %','End, %','Responsive'}, ...
        'Data',[rows(:,1:2),100*rows(:,1:2)/result.capacity,rows(:,3)]);
    set(selectionInfo,'String','Select interval to show its midpoint in Model.');
 else
    a=[coverage.alphaDeg].'; b=[coverage.betaDeg].'; p=[coverage.blindPercent].';
    scatter(plotAx,b,a,65,p,'filled'); colormap(plotAx,parula(64)); caxis(plotAx,[0 100]); colorbar(plotAx);
    xlabel(plotAx,'Beta, deg'); ylabel(plotAx,'Alpha, deg');
    title(plotAx,'Blind fraction, % (completed angle pairs only)');
    set(tableView,'ColumnName',{'Alpha, deg','Beta, deg','Blind, %','Blind, m^3','Largest blind, m^3'}, ...
        'Data',[a,b,p,[coverage.blindVolume].',[coverage.largestBlindVolume].']);
    set(selectionInfo,'String','Select an angle row to open its intervals.');
 end
 grid(plotAx,'on');
end
function saveMat(~,~)
 if running||isempty(result)||result.completedPairs==0, return; end
 [name,folder]=uiputfile('*.mat','Save calibration snapshot','calibration.mat');
 if isequal(name,0), return; end
 try
    calibration=result; save(fullfile(folder,name),'calibration');
 catch err
    errordlg(err.message,'Export MAT');
 end
end
function saveCsv(~,~)
 if running||isempty(result)||result.completedPairs==0, return; end
 [name,folder]=uiputfile('*.csv','Save calibration readings','calibration.csv');
 if isequal(name,0), return; end
 try
    exportTankCalibrationCSV(result,fullfile(folder,name));
 catch err
    errordlg(err.message,'Export CSV');
 end
end
end

function a=angleRange(row)
validateattributes(row,{'numeric'},{'real','finite','numel',3});
lo=row(1); hi=row(2); step=row(3);
if lo<-45||hi>45||lo>hi||step<=0
    error('Angles must lie in [-45,45] deg with start <= end and positive step.');
end
if (hi-lo)/step>2000, error('Too many angular samples.'); end
a=lo:step:hi;
if hi-a(end)>16*eps(max(1,abs(hi))), a(end+1)=hi; else, a(end)=hi; end
end
