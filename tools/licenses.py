from pathlib import Path
from urllib.parse import urlparse,unquote
import re,json
p=Path(__file__).resolve().parent.parent
packages=json.loads((p/'.dart_tool/package_config.json').read_text())['packages']
lock=(p/'pubspec.lock').read_text()
versions=dict(re.findall(r'^  (\w+):\n(?:    .*\n)*?    version: "([^"]+)"',lock,re.M))
rows=['# Dependency inventory','',
'The lockfile pins the following direct, transitive and test packages. Flutter includes the runtime notice collection under data/flutter_assets/NOTICES.Z and displays it in About. Source packages include copies of the license files under licenses/.','',
'| Package | Version | License text |','|---|---|---|']
out=p/'licenses'
out.mkdir(exist_ok=True)
for pkg in packages:
 name=pkg['name']
 if name=='tactora':continue
 uri=unquote(urlparse(pkg['rootUri']).path)
 root=Path(uri.lstrip('/') if re.match('^/[a-zA-Z]:',uri) else uri)
 file=root/'LICENSE'
 if not file.exists():file=root.parent.parent/'LICENSE'
 if not file.exists():raise RuntimeError(name)
 data=file.read_bytes()
 (out/(name+'.txt')).write_bytes(data)
 text=data.decode('utf8','ignore').lower()
 kind='Apache 2.0' if 'apache license' in text[:2000] else 'MIT' if 'permission is hereby granted' in text else 'BSD 3-Clause' if 'neither the name' in text else 'BSD' if 'redistribution and use' in text else 'See notices'
 if name=='sky_engine':kind='Flutter engine and bundled notices'
 rows.append('| '+name+' | '+versions.get(name,'SDK').replace('0.0.0','Flutter 3.50.2')+' | ['+kind+'](licenses/'+name+'.txt) |')
rows.extend(['','## Windows and tooling','',
'Flutter 3.50.2 stable with Dart 3.14.2. The Windows x64 runner is derived from the Flutter desktop template. Flutter engine 243fd89367 and ICU are covered by the [engine notices](licenses/sky_engine.txt). Material Icons are distributed with Flutter. Segoe UI and Segoe MDL2 Assets are referenced as Windows system fonts. No system font files are copied.',
'',
'The app-local Microsoft Visual C++ 14.44 runtime DLLs are Microsoft redistributables. See the [Visual Studio 2022 redistribution list](https://learn.microsoft.com/visualstudio/releases/2022/redistribution) and the applicable Microsoft license. Microsoft Windows SDK 10.0.26100, MSVC 19.44, CMake 3.31.6 and Ninja 1.13.2 are build tools. No compiler, SDK or developer environment is included.',
'',
'Inno Setup 6.7.3 generates the installer and uninstaller. Its [license](https://jrsoftware.org/files/is/license.txt) applies to those components. Review commercial licensing and Microsoft redistribution rights before commercial distribution. Python and Pillow are optional to regenerate the original brand assets.'])
(p/'DEPENDENCIES.md').write_text('\n'.join(rows)+'\n',encoding='utf8')
