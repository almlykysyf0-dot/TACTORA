"""Package project files only, excluding machine-specific and generated artifacts."""
import sys,zipfile
from pathlib import Path
root=Path(__file__).resolve().parent.parent
dest=Path(sys.argv[1]).resolve()
dest.mkdir(exist_ok=True,parents=True)
dirs={'lib','test','assets','tools','windows','licenses','installer'}
files={'pubspec.lock','pubspec.yaml','.metadata','.gitignore','.clang-format','analysis_options.yaml','LICENSE'}
with zipfile.ZipFile(dest/'TACTORA_Source_Code.zip','w',zipfile.ZIP_DEFLATED) as out:
 for folder in sorted(dirs):
  for f in sorted((root/folder).rglob('*')):
   path=f.relative_to(root)
   if f.is_file() and not f.is_symlink() and not set(path.parts)&{'ephemeral','__pycache__','.vs','build'} and f.suffix not in ['.obj','.exe','.dll','.pdb']:
    out.write(f,'TACTORA/'+path.as_posix())
 for f in sorted(root.iterdir()):
  if f.is_file() and (f.name in files or f.suffix=='.md'):out.write(f,'TACTORA/'+f.name)
with zipfile.ZipFile(dest/'TACTORA_Source_Code.zip') as bundle:
 assert bundle.testzip() is None
 assert 'TACTORA/windows/runner/native/runtime.h' in bundle.namelist()
