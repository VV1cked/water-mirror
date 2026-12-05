function ok=tankTableQt(token)
% Load a small Qt adapter without touching Octave's private graphics ABI.
% Build once per source/Octave/platform in a temporary cache, never in the repo.
persistent ready unavailable;
ok=false;
if ~exist('OCTAVE_VERSION','builtin')||~isempty(unavailable), return; end
try
    if isempty(ready)
        source=fullfile(fileparts(mfilename('fullpath')),'native','water_mirror_qt_table.cc');
        build=__octave_config_info__('build_environment');
        major=regexp(build.QT_LIBS,'Qt([56])Widgets','tokens','once');
        if isempty(major), error('Cannot identify the Qt version used by Octave.'); end
        major=major{1};
        fingerprint=hash('sha256',fileread(source));
        cache=fullfile(tempdir,'water-mirror-qt',OCTAVE_VERSION,computer, ...
            ['qt' major],fingerprint(1:16));
        binary=fullfile(cache,'water_mirror_qt_table.oct');
        if exist(binary,'file')~=3
            if exist(cache,'dir')~=7, mkdir(cache); end
            if ispc
                qt=fullfile(fileparts(__octave_config_info__('bindir')),['qt' major]);
                include=fullfile(qt,'include');
                flags={['-I' include],['-I' fullfile(include,'QtCore')], ...
                    ['-I' fullfile(include,'QtGui')],['-I' fullfile(include,'QtWidgets')], ...
                    ['-L' fullfile(qt,'lib')],['-lQt' major 'Widgets'], ...
                    ['-lQt' major 'Gui'],['-lQt' major 'Core']};
            else
                [status,output]=system(['pkg-config --cflags --libs Qt' major 'Widgets']);
                if status~=0, error('Qt development files are unavailable.'); end
                flags=strsplit(strtrim(output));
            end
            [output,status]=mkoctfile('-std=c++17',source,flags{:},'-o',binary);
            if status~=0, error('Qt table adapter build failed: %s',output); end
        end
        addpath(cache,'-begin'); ready=true;
        atexit('tankTableQtShutdown');
    end
    state=water_mirror_qt_table(token);
    ok=state.found&&~state.wordWrap;
    if ~ok, error('The Qt table widget was not found.'); end
catch err
    unavailable=true;
    warning('waterMirror:TableQt','Single-line Qt tables unavailable: %s',err.message);
end
end
