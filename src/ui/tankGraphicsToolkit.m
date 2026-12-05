function tankGraphicsToolkit()
% Classic controls and uitable require the Qt toolkit in GNU Octave.
if exist('OCTAVE_VERSION','builtin')==0, return; end
if ~any(strcmp(available_graphics_toolkits(),'qt'))
    error('waterMirror:QtRequired', ...
        ['The application requires Octave with Qt graphics. Start the Octave GUI ', ...
         '(octave --gui), not octave-cli. Numerical functions and ', ...
         'run_water_mirror_tests(false) also work in octave-cli.']);
end
graphics_toolkit('qt');
end
