"""Exercise a running Android emulator through accessibility, then save real screenshots."""
from pathlib import Path
import re
import subprocess
import time
import xml.etree.ElementTree as ET

ROOT = Path(__file__).resolve().parent / 'store'
ROOT.mkdir(parents=True, exist_ok=True)
PACKAGE = 'dev.perinidev.prisma_pour'


def adb(*args, binary=False):
    return subprocess.check_output(['adb', *args], timeout=60, text=not binary)


def hierarchy():
    adb('shell', 'uiautomator', 'dump', '/sdcard/window.xml')
    root = ET.fromstring(adb('exec-out', 'cat', '/sdcard/window.xml'))
    return list(root.iter('node'))


def find(nodes, label):
    for node in nodes:
        text = node.get('content-desc', '') or node.get('text', '')
        if text.startswith(label):
            return node
    raise AssertionError(f'Not visible in Android UI: {label}')


def tap(node):
    bounds = node.get('bounds', '')
    coords = [int(x) for x in re.findall(r'\d+', bounds)]
    assert len(coords) == 4, bounds
    adb('shell', 'input', 'tap', str((coords[0] + coords[2]) // 2),
        str((coords[1] + coords[3]) // 2))


def screenshot(name):
    path = ROOT / name
    path.write_bytes(adb('exec-out', 'screencap', '-p', binary=True))
    print(f'Saved {path} ({path.stat().st_size} bytes)')


if __name__ == '__main__':
    adb('install', '-r', 'flutter_app/build/app/outputs/flutter-apk/app-debug.apk')
    adb('shell', 'am', 'start', '-n', f'{PACKAGE}/.MainActivity')
    time.sleep(7)
    assert adb('shell', 'pidof', PACKAGE).strip(), 'App did not start'
    try:
        nodes = hierarchy()
        find(nodes, 'Prisma Pour')
        find(nodes, 'Frasco 1:')
        find(nodes, 'Frasco 4: vazio')
        screenshot('android-phone-casual.png')
        tap(find(nodes, 'Frasco 1:'))
        time.sleep(.5)
        tap(find(hierarchy(), 'Frasco 4: vazio'))
        time.sleep(1.7)
        after = hierarchy()
        first = find(after, 'Frasco 1:').get('content-desc', '')
        fourth = find(after, 'Frasco 4:').get('content-desc', '')
        assert 'Coral, Ciano, Limão' in first, first
        assert 'Frasco 4: Coral' in fourth, fourth
        tap(find(after, 'Desafio crescente'))
        time.sleep(.8)
        find(hierarchy(), 'Fases cada vez mais difíceis.')
        screenshot('android-phone-desafio.png')
        print('Android launch, legal pour, and mode switch: OK')
    except Exception:
        screenshot('android-smoke-failure.png')
        raise
