function [binary,cacheHit]=tankQtCachedBuild(root,key,builder)
% Octave-only native build cache. Never trust an existing .oct by its name.
% Private directories prevent cross-user replacement; a content hash detects
% incomplete/corrupt builds. Publish complete, content-addressed entries only.
if isempty(regexp(key,'^[0-9a-f]{64}$','once')), error('tankQtCache:Key','Invalid build key.'); end
if ~is_absolute_filename(root), error('tankQtCache:Root','Use an absolute cache path.'); end
oldmask=umask(77); restore=onCleanup(@()umask(oldmask)); %#ok<NASGU>
parent=root;
while exist(parent,'dir')~=7
    next=fileparts(parent);
    if strcmp(next,parent)||isempty(next), error('tankQtCache:Root','Use an absolute cache path.'); end
    parent=next;
end
trustedPath(parent,false);
if exist(root,'dir')~=7
    [ok,message]=mkdir(root); if ~ok, error('tankQtCache:Create','%s',message); end
end
trustedPath(root,true); root=canonicalize_file_name(root);
trustedPath(root,true);
index=fullfile(root,[key '.sha256']);
binary=''; cacheHit=false;
if exist(index,'file')
    regularFile(index);
    digest=strtrim(fileread(index));
    if ~isempty(regexp(digest,'^[0-9a-f]{64}$','once'))
        candidate=fullfile(root,['bin-' digest],'water_mirror_qt_table.oct');
        if validBinary(candidate,digest), binary=candidate; cacheHit=true; return; end
    end
end
stage=tempname(root);
[ok,message]=mkdir(stage);
if ~ok||~isempty(message), error('tankQtCache:Stage','Cannot create a fresh build directory.'); end
trustedPath(stage,true);
cleanup=onCleanup(@()removeStage(stage)); %#ok<NASGU>
built=fullfile(stage,'water_mirror_qt_table.oct');
builder(built); regularFile(built); digest=fileHash(built);
entry=fullfile(root,['bin-' digest]);
binary=fullfile(entry,'water_mirror_qt_table.oct');
if exist(entry,'dir')==7
    trustedPath(entry,true);
    if ~validBinary(binary,digest)
        % Quarantine a corrupt entry rather than loading it or deleting paths
        % recursively. A concurrent reader will simply miss and rebuild it.
        [status,message]=rename(entry,[tempname(root) '-corrupt']);
        if status~=0, error('tankQtCache:Publish','%s',message); end
    end
end
if exist(entry,'dir')~=7
    [status,message]=rename(stage,entry);
    if status~=0&&~validBinary(binary,digest), error('tankQtCache:Publish','%s',message); end
end
if ~validBinary(binary,digest), error('tankQtCache:Integrity','Compiled binary failed integrity verification.'); end
pending=tempname(root); pendingCleanup=onCleanup(@()removeFile(pending)); %#ok<NASGU>
f=fopen(pending,'wt'); if f<0, error('tankQtCache:Index','Cannot write the cache index.'); end
fprintf(f,'%s\n',digest); status=fclose(f);
if status~=0, error('tankQtCache:Index','Cannot finish the cache index.'); end
[ok,message]=movefile(pending,index,'f');
if ~ok, error('tankQtCache:Index','%s',message); end
end

function yes=validBinary(path,digest)
yes=false;
if exist(fileparts(path),'dir')~=7, return; end
trustedPath(fileparts(path),true);
if exist(path,'file')==0, return; end
regularFile(path); yes=strcmp(fileHash(path),digest);
end

function regularFile(path)
[info,status]=lstat(path);
if status~=0||isempty(info.modestr)||info.modestr(1)~='-'
    error('tankQtCache:File','Expected a regular cache file: %s',path);
end
end

function digest=fileHash(path)
f=fopen(path,'rb'); if f<0, error('tankQtCache:Read','Cannot read the cache binary.'); end
cleanup=onCleanup(@()fclose(f)); %#ok<NASGU>
bytes=fread(f,Inf,'*uint8'); digest=hash('sha256',char(bytes.'));
end

function trustedPath(path,private)
% Check before canonicalizing: following a pre-planted symlink is unsafe.
leaf=true;
while true
    [info,status]=lstat(path);
    if status~=0||isempty(info.modestr)||info.modestr(1)~='d'
        error('tankQtCache:Directory','Cache paths must be real directories: %s',path);
    end
    if isunix
        owned=info.uid==geteuid(); rootOwned=info.uid==0;
        writable=bitand(info.mode,18)~=0; % group/other write: octal 0022
        sticky=rootOwned&&bitand(info.mode,512)~=0; % root-owned /tmp (01000)
        if (~owned&&~rootOwned)||(writable&&~sticky)|| ...
                (leaf&&private&&(~owned||bitand(info.mode,63)~=0))
            error('tankQtCache:Permissions','Cache directory ownership/permissions are unsafe: %s',path);
        end
    end
    next=fileparts(path);
    if isempty(next)||strcmp(next,path), break; end
    path=next; leaf=false;
end
end

function removeFile(path)
if exist(path,'file'), unlink(path); end
end

function removeStage(stage)
% Only the known build output is removed; never recurse into cache paths.
if exist(stage,'dir')==7
    removeFile(fullfile(stage,'water_mirror_qt_table.oct'));
    rmdir(stage);
end
end
