function report=run_water_mirror_tests(includeGraphics)
% Run all standalone regression tests; false skips graphics smoke tests.
% No MATLAB Unit Test toolbox is required. Failures are reported together.
if nargin<1, includeGraphics=true; end
if ~(isscalar(includeGraphics)&&(islogical(includeGraphics)||isnumeric(includeGraphics))&&isreal(includeGraphics)&&any(includeGraphics==[0 1]))
    error('run_water_mirror_tests:Graphics','includeGraphics must be true or false.');
end
root=setup_water_mirror(true);
if includeGraphics, tankGraphicsToolkit(); end
files=dir(fullfile(root,'tests','test_*.m'));
names=sort({files.name});
graphics={'test_calibrationPlotPanel.m','test_drawTankSensors.m','test_tankSensorRendering.m','test_waterMirrorWorkspace.m','test_parallelSensorDialog.m'};
if ~includeGraphics, names=names(~ismember(names,graphics)); end
report=repmat(struct('name','','passed',false,'seconds',0,'message',''),numel(names),1);
for k=1:numel(names)
    [~,name]=fileparts(names{k});
    report(k).name=name; timer=tic;
    try
        expected=fullfile(root,'tests',names{k});
        if ~strcmp(which(name),expected)
            error('run_water_mirror_tests:Path','Test is shadowed: %s',name);
        end
        feval(name);
        report(k).passed=true;
    catch err
        report(k).message=sprintf('%s: %s',err.identifier,err.message);
        for j=1:numel(err.stack)
            report(k).message=sprintf('%s\n  %s:%d',report(k).message,err.stack(j).name,err.stack(j).line);
        end
    end
    report(k).seconds=toc(timer);
    if report(k).passed, state='PASS'; else, state='FAIL'; end
    fprintf('%s %s (%.3f s)\n',state,name,report(k).seconds);
    if ~report(k).passed, fprintf(2,'%s\n',report(k).message); end
end
fprintf('%d/%d tests passed.\n',sum([report.passed]),numel(report));
if any(~[report.passed])
    error('run_water_mirror_tests:Failed','%d test(s) failed.',sum(~[report.passed]));
end
end
