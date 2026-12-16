"""Check packaged admin templates and IIS route/private-path separation."""
from pathlib import Path
from zipfile import ZipFile
import re

root = Path(__file__).resolve().parents[2]
with ZipFile(root / 'dist/windows-payload.zip') as archive:
    names = set(archive.namelist())
    for folder in ('logs', 'backups'):
        for path in (root / 'App/Views/admin' / folder).glob('*.twig'):
            name = path.relative_to(root).as_posix()
            assert archive.read(name) == path.read_bytes(), name
    assert not any(n.startswith(('logs/', 'backups/', 'storage/', 'secrets/')) for n in names)
    assert '.env' not in names

source = (root / 'installer/windows/Provision.ps1').read_text(encoding='utf-8-sig')
pattern = re.search(r'<rule name="Block private paths".*?<match url="([^"]+)"', source).group(1)
for path in ('admin/backups', 'admin/backups/bd/criar', 'admin/logs', 'admin/logs/exportar'):
    assert not re.search(pattern, path, re.I), path
for path in ('.env', 'admin/.env', 'vendor/autoload.php', 'App/Core/Auth.php',
             'secrets/password.txt', 'storage/state.json', 'backups/Completos/test.zip',
             'uploads/test.txt', 'admin/test.php'):
    assert re.search(pattern, path, re.I), path
print('OK: admin templates included; operational data excluded; admin routes allowed; private paths blocked.')
