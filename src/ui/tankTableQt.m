function ok=tankTableQt(token)
% Octave Qt adapter, built and verified in a private per-user cache.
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
        if ispc
            qt=fullfile(fileparts(__octave_config_info__('bindir')),['qt' major]);
            include=fullfile(qt,'include');
            flags={['-I' include],['-I' fullfile(include,'QtCore')], ...
                ['-I' fullfile(include,'QtGui')],['-I' fullfile(include,'QtWidgets')], ...
                ['-L' fullfile(qt,'lib')],['-lQt' major 'Widgets'], ...
                ['-lQt' major 'Gui'],['-lQt' major 'Core']};
            version=regexp(fileread(fullfile(include,'QtCore','qtcoreversion.h')), ...
                'QTCORE_VERSION_STR\s+"([^"]+)"','tokens','once');
            if isempty(version), error('Cannot read the Qt header version.'); end
            qtVersion=version{1};
            base=getenv('LOCALAPPDATA');
            if isempty(base), error('LOCALAPPDATA is not defined.'); end
        else
            [status,output]=system(['pkg-config --cflags --libs Qt' major 'Widgets']);
            if status~=0, error('Qt development files are unavailable.'); end
            flags=strsplit(strtrim(output));
            [status,qtVersion]=system(['pkg-config --modversion Qt' major 'Core']);
            if status~=0, error('Cannot read the Qt version.'); end
            base=getenv('XDG_CACHE_HOME');
            if isempty(base), base=fullfile(tilde_expand('~'),'.cache'); end
        end
        % Include the compiler actually used by mkoctfile, its version, build
        % flags and the complete Qt version, not just the Qt major ABI.
        config=struct();
        for name={'CXX','CXXFLAGS','CPPFLAGS','LDFLAGS','DL_LDFLAGS','CXXPICFLAG'}
            [value,status]=mkoctfile('-p',name{1});
            if status~=0, error('Cannot query mkoctfile %s.',name{1}); end
            config.(name{1})=value;
        end
        [status,compilerVersion]=system([quoteExecutable(config.CXX) ' --version']);
        if status~=0, error('Cannot identify the native compiler.'); end
        identity=struct('source',hash('sha256',fileread(source)), ...
            'octave',OCTAVE_VERSION,'platform',computer,'qt',strtrim(qtVersion), ...
            'compilerVersion',strtrim(compilerVersion),'config',config, ...
            'flags',{{'-std=c++17',flags{:}}});
        key=hash('sha256',jsonencode(identity));
        binary=tankQtCachedBuild(fullfile(base,'water-mirror','qt'),key,@compile);
        addpath(fileparts(binary),'-begin');
        loaded=canonicalize_file_name(which('water_mirror_qt_table'));
        expected=canonicalize_file_name(binary);
        if ispc, same=strcmpi(loaded,expected); else, same=strcmp(loaded,expected); end
        if ~same
            error('Another Qt adapter is already loaded. Restart Octave to load the verified build.');
        end
        ready=true; atexit('tankTableQtShutdown');
    end
    state=water_mirror_qt_table(token);
    ok=state.found&&~state.wordWrap;
    if ~ok, error('The Qt table widget was not found.'); end
catch err
    unavailable=true;
    warning('waterMirror:TableQt','Single-line Qt tables unavailable: %s',err.message);
end

function compile(binary)
    [output,status]=mkoctfile('-std=c++17',source,flags{:},'-o',binary);
    if status~=0, error('Qt table adapter build failed: %s',output); end
end
end

function quoted=quoteExecutable(path)
if ispc
    if any(ismember(path,[char(0) char(10) char(13) '"%']))
        error('Unsupported compiler executable path.');
    end
    quoted=['"' path '"'];
else
    quoted=['''' strrep(path,'''','''"''"''') ''''];
end
end
