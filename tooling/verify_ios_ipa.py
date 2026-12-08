#!/usr/bin/env python3
"""Checks the exported distribution artifact on macOS before publishing."""
from pathlib import Path
import plistlib
import subprocess
import tempfile
import zipfile

root = Path(__file__).resolve().parent.parent
ipas = list((root / 'build/ios/ipa').glob('*.ipa'))
if len(ipas) != 1:
    raise SystemExit(f'Esperado exatamente um IPA; encontrado(s): {len(ipas)}')
ipa = ipas[0]
with zipfile.ZipFile(ipa) as z:
    if z.testzip() is not None:
        raise SystemExit('IPA corrompido')
    matches = [name for name in z.namelist()
               if name.startswith('Payload/') and name.count('/') == 2
               and name.endswith('.app/Info.plist')]
    if len(matches) != 1:
        raise SystemExit('Info.plist principal nao encontrado no IPA')
    app_name = matches[0].split('/')[1]
    info = plistlib.loads(z.read(matches[0]))
    for key, expected in {'CFBundleIdentifier': 'br.com.softsistemas.carnesmerces',
                          'CFBundleShortVersionString': '1.6.49',
                          'CFBundleVersion': '214'}.items():
        if str(info.get(key)) != expected:
            raise SystemExit(f'{key} incorreto: {info.get(key)}; esperado {expected}')
    if info.get('UIDeviceFamily') != [1]:
        raise SystemExit(f'IPA nao e iPhone-only: UIDeviceFamily={info.get("UIDeviceFamily")}')
    print('UIDeviceFamily=[1] validado no IPA final')
# ditto preserves the symlinks and permissions of the exported app.
with tempfile.TemporaryDirectory() as work:
    subprocess.run(['ditto', '-x', '-k', str(ipa), work], check=True)
    app = Path(work) / 'Payload' / app_name
    subprocess.run(['codesign', '--verify', '--strict', str(app)], check=True)
    details = subprocess.run(['codesign', '-dv', '--verbose=4', str(app)],
                             capture_output=True, text=True, check=True)
    if not any(line.startswith(('Authority=Apple Distribution:', 'Authority=iPhone Distribution:'))
               for line in (details.stderr + '\n' + details.stdout).splitlines()):
        raise SystemExit('IPA sem assinatura Apple Distribution reconhecida')
final = ipa.with_name('Carnes_Merces_1.6.49_214_SIGNED.ipa')
if ipa != final:
    ipa.rename(final)
print(f'IPA assinado validado: {final.name}')
