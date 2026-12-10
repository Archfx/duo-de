"""Execute the actual boot-patch hunk against a fake charger and settings command."""
import os
import pathlib
import subprocess
import sys

patch, work = pathlib.Path(sys.argv[1]), pathlib.Path(sys.argv[2])
old, new = [], []
in_hunk = False
for line in patch.read_text().splitlines():
    if line.startswith('@@'):
        in_hunk = True
        continue
    if line.startswith('-- '):
        break
    if not in_hunk:
        continue
    if line.startswith((' ', '-')):
        old.append(line[1:])
    if line.startswith((' ', '+')):
        new.append(line[1:])
fixture = work / 'charger'
fixture.mkdir()
(fixture / 'phh-on-data.sh').write_text('\n'.join(old) + '\n')
subprocess.run(['git', 'apply', '--check', str(patch)], cwd=fixture, check=True)
subprocess.run(['git', 'apply', str(patch)], cwd=fixture, check=True)
script = (fixture / 'phh-on-data.sh').read_text()
# The hunk includes enclosing shell context, so run only its charger block.
start = script.index('    # Default on;')
end = script.index('    chmod ', start)
block = script[start:end].replace('/sys/devices/platform/soc/soc:surface_util/ms_pen_charger/ms_pen_charger', str(fixture / 'value'))
subprocess.run(['bash', '-n'], input=block, text=True, check=True)
# The sysfs node is inverted: 0 charges, 1 stops.
stub = '''settings() {
    case "$*" in
        "get global duo_pen_charge_enabled") printf "%s" "$SAVED" ;;
        "get global duo_pen_charge_plugged_only") printf "%s" "$PLUGGED" ;;
        *) exit 9 ;;
    esac
}
'''
for saved, plugged, expected in [('0', 'null', '1'), ('1', 'null', '0'), ('null', 'null', '0'), ('', '', '0'),
                                  ('unexpected', '0', '0'), ('1', '1', '1'), ('0', '1', '1')]:
    subprocess.run(['bash', '-eu'], input=stub + block, text=True,
                   env={**os.environ, 'SAVED': saved, 'PLUGGED': plugged}, check=True)
    assert (fixture / 'value').read_text() == expected + '\n', (saved, plugged)
print('Charger boot tests passed')
