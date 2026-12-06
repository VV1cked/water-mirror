function test_tankQtCachedBuild
% Exercise cache publication and tamper recovery without loading native code.
if ~exist('OCTAVE_VERSION','builtin')
    disp('Qt build cache is Octave-only; skipped.'); return;
end
root=tempname; count=0;
cleanup=onCleanup(@()removeTestCache(root)); %#ok<NASGU>
key=hash('sha256','source + compiler + Qt version + flags');
[binary,hit]=tankQtCachedBuild(root,key,@build);
assert(~hit&&count==1&&exist(binary,'file'));
[again,hit]=tankQtCachedBuild(root,key,@build);
assert(hit&&count==1&&strcmp(binary,again));
% A truncated/pre-planted .oct is never accepted just because it exists.
f=fopen(binary,'wb'); fwrite(f,'corrupt'); fclose(f);
[fixed,hit]=tankQtCachedBuild(root,key,@build);
assert(~hit&&count==2&&strcmp(fixed,binary));
assert(strcmp(fileread(fixed),'test binary, never executed'));
% Invalid metadata must not form a path outside the cache.
index=fullfile(root,[key '.sha256']);
f=fopen(index,'wt'); fprintf(f,'../../foreign'); fclose(f);
[~,hit]=tankQtCachedBuild(root,key,@build); assert(~hit&&count==3);
% Changes to the caller's build identity must trigger a new build.
otherKey=hash('sha256','different compiler / Qt minor / build flags');
[~,hit]=tankQtCachedBuild(root,otherKey,@build); assert(~hit&&count==4);
% A failed compiler must not publish a reusable entry.
failed=false; badKey=hash('sha256','failed compiler');
try, tankQtCachedBuild(root,badKey,@failBuild);
catch err, failed=strcmp(err.identifier,'testCache:Build'); end
assert(failed&&exist(fullfile(root,[badKey '.sha256']),'file')==0);
if isunix
    info=lstat(root); assert(info.uid==geteuid()&&bitand(info.mode,63)==0);
    % Reject symlinked metadata and insecure pre-existing cache roots.
    unlink(index); symlink(fullfile(root,[otherKey '.sha256']),index);
    failed=false;
    try, tankQtCachedBuild(root,key,@build);
    catch err, failed=strcmp(err.identifier,'tankQtCache:File'); end
    assert(failed); unlink(index);
    unsafe=fullfile(root,'unsafe'); oldmask=umask(0); mkdir(unsafe); umask(oldmask);
    failed=false;
    try, tankQtCachedBuild(unsafe,key,@build);
    catch err, failed=strcmp(err.identifier,'tankQtCache:Permissions'); end
    assert(failed);
end
disp('Qt cache integrity, build identity and publication tests passed.');
function build(path)
    count=count+1; f=fopen(path,'wb'); fwrite(f,'test binary, never executed'); fclose(f);
end
function failBuild(path)
    f=fopen(path,'wb'); fwrite(f,'partial build'); fclose(f);
    error('testCache:Build','Deliberate build failure.');
end
end

function removeTestCache(root)
if exist(root,'dir')~=7, return; end
% Verify the absolute target is a child of the system temp directory before
% recursively removing this test's own randomly named fixture.
target=canonicalize_file_name(root); base=canonicalize_file_name(tempdir);
assert(strncmpi(target,[base filesep],numel(base)+1)&&numel(target)>numel(base)+1);
rmdir(target,'s');
end
