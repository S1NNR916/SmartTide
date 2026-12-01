import hashlib,json,zipfile,difflib,csv
from pathlib import Path
R=Path('/tmp/b17');B=next((R/'base').iterdir());C=next((R/'candidate').iterdir());V=R/'v';D=Path('/mnt/data');name='MODPACK_HOTFIX146_27_SMARTFAMILY_NEXT68.1_R9_SMM_143_FIX_B17_FULL_INSTALL';parent='c608e4ab491d732b00314c4a010f839f92ad6b99c1f1a78bc654dfc6b8fc7f01';ps='e41206b487a7fe083f008d0530a4477b3eb8e011695f7e30541a3acf7c633dfc'
def sha(x):return hashlib.sha256(x).hexdigest()
def manifest(root,paths):return ''.join(f'{sha((root/p).read_bytes())}  {p}\n' for p in sorted(paths))
def files(root):return {p.relative_to(root).as_posix() for p in root.rglob('*') if p.is_file()}
def source(root):
 lines=[]
 for p in sorted(files(root)):
  if not p.startswith('mods/'):continue
  data=(root/p).read_bytes()
  if p.endswith('/BetterInventory.lua'):
   a=data.splitlines(keepends=True);assert b'NEXT68.1_SOURCE_ID' in a[1];data=b''.join(a[:1]+a[2:])
  lines.append(f'{sha(data)}  {p}\n')
 return ''.join(lines)
def check(root,m):
 s=(root/m).read_text().splitlines(); paths=files(root)-{m};assert len(s)==len(paths); assert sorted(s)==sorted(manifest(root,paths).splitlines());return len(paths)
print('B16_INSTALL_MANIFEST',check(B,'chatgpt-readme-first/MANIFEST_SHA256.txt'));print('B16_VALIDATION_MANIFEST',check(V,'MANIFEST_SHA256.txt'));assert sha(source(B).encode())==ps
rows=[];patch=[]
for p in sorted(files(B)|files(C)):
 if not p.startswith('mods/'):continue
 a=(B/p).read_bytes();b=(C/p).read_bytes()
 if a==b:continue
 assert p.endswith('.lua');d=list(difflib.unified_diff(a.decode().splitlines(True),b.decode().splitlines(True),fromfile='B16/'+p,tofile='B17/'+p));add=sum(x.startswith('+') and not x.startswith('+++') for x in d);rem=sum(x.startswith('-') and not x.startswith('---') for x in d);rows.append(dict(path=p,added=add,removed=rem,net=add-rem));patch+=d
(R/'PRODUCTION_143.patch').write_text(''.join(patch));
with (R/'FUNCTIONAL_DIFF_143.csv').open('w',newline='') as f:w=csv.DictWriter(f,fieldnames=rows[0]);w.writeheader();w.writerows(rows)
fp=sha(source(C).encode());marker=C/'mods/BetterInventory/scripts/mods/BetterInventory/BetterInventory.lua';a=marker.read_bytes().splitlines(keepends=True);a[1]=f'if type(mod.info)=="function" then mod:info("NEXT68.1_SOURCE_ID release=SMARTFAMILY_NEXT68.1 source_sha256={fp} revision=17 build=R9_SMM_143_FIX_B17") end\n'.encode();marker.write_bytes(b''.join(a));assert sha(source(C).encode())==fp
r=C/'chatgpt-readme-first';(r/'SMM_143_SOURCE_FILES_SHA256.txt').write_text(source(C));(r/'SMM_143_SOURCE_FINGERPRINT.json').write_text(json.dumps(dict(build='R9_SMM_143_FIX_B17',source_sha256=fp,files=len(source(C).splitlines()),scope='all mods files; BetterInventory.lua line 2 release marker excluded',parent_sha256=parent,parent_source_sha256=ps,algorithm='SHA-256 of sorted UTF-8 lines, lowercase SHA-256, two spaces, path, LF.'),indent=2)+'\n')
v=json.loads((C/'MODPACK_VERSION.json').read_text());v.update(release='Smart Family NEXT68.1 R9 SMM 1.4.3 B17 OFFLINE CANDIDATE (PARTIAL)',build='R9_SMM_143_FIX_B17',this_installer_name=name+'.zip',this_validation_name='SmartFamily_NEXT68.1_R9_SMM_143_FIX_B17_VALIDATION.zip',install_root_preserved=name,revision=17,parent_revision=16,parent_build='R9_SMM_143_FIX_B16',previous_candidate_sha256=parent,parent_source_sha256=ps,source_sha256=fp,comparison_scope='DIRECT_B16_B17_ONLY_USER_AUTHORIZED',verification_scope='Partial candidate: native Voidblast marker evidence and bounded full charge; controlled Staff and melee special executions. Full F/G and matrices not certified.',functional_lua_files_changed=len(rows),functional_lines_added=sum(x['added'] for x in rows),functional_lines_removed=sum(x['removed'] for x in rows),modified_modules=['SmartAiming'],release_gate='PARTIAL_NOT_RELEASE_APPROVED',release_pass=False,live_verified=False);v['component_versions'].update({k:str(v['component_versions'].get(k,'existing'))+'-143-b17' for k in ('SmartAiming',)});(C/'MODPACK_VERSION.json').write_text(json.dumps(v,indent=2)+'\n');(r/'SMM_143_FIX_README.md').write_text('# B17 PARTIAL - NOT RELEASE APPROVED\n\nDirect parent B16 only. Native Voidblast marker evidence and bounded full-charge correction. Partial controlled offline Staff and melee special executions; complete F/G and matrices not certified. No LIVE test. Refer to separate B17 validation archive. Existing settings and SmartMatchmaking untouched.\n')
m='chatgpt-readme-first/MANIFEST_SHA256.txt';(C/m).write_text(manifest(C,files(C)-{m}));print('B17_MANIFEST',check(C,m));zpath=D/(name+'.zip');
with zipfile.ZipFile(zpath,'w',zipfile.ZIP_DEFLATED,compresslevel=6) as z:
 for p in sorted(files(C)):z.write(C/p,name+'/'+p)
with zipfile.ZipFile(zpath) as z:
 assert z.testzip() is None;assert len(z.namelist())==len(set(z.namelist()))==len(files(C));assert all(z.read(name+'/'+p)==(C/p).read_bytes() for p in files(C))
zs=sha(zpath.read_bytes());print('B17_ARCHIVE',zs,'SOURCE',fp,'DIFF',rows);(R/'candidate_identity.json').write_text(json.dumps(dict(archive_sha256=zs,source_sha256=fp,build=v['build'],path=str(zpath),files=len(files(C))-1,production=rows),indent=2))
