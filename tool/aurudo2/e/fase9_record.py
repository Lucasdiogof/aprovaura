"""Grava as telas reais do laboratório da fase 9 num emulador isolado e mede o que dá para medir.

  python tool/aurudo2/e/fase9_record.py <serial> <pasta_saida> [cenas...]
  cenas: questoes conquistas resultado100 medicao (padrão: todas)

Dirige a interface pelo texto (uiautomator), porque a sessão embaralha as alternativas. Para cada
cena salva o vídeo (screenrecord), o `dumpsys gfxinfo` da cena (quadros da interface do sistema)
e amostras de memória/CPU. A medição grava as linhas AURUDO_BENCH do logcat.
Nunca use o emulador compartilhado (emulator-5554): passe o serial do emulador isolado.
"""
import json, re, subprocess, sys, threading, time
import xml.etree.ElementTree as ET
from pathlib import Path

PKG = 'com.lucasdiogof.aprovaura.aurudolab'
SERIAL = sys.argv[1]
OUT = Path(sys.argv[2])
SCENES = sys.argv[3:] or ['questoes', 'conquistas', 'resultado100', 'medicao']
ANSWERS = {  # início do enunciado -> início da alternativa certa
    'Qual é o resultado': '7/8', 'Em "Os alunos': 'oposição', 'A fotossíntese': 'Cloroplasto',
    'Qual destes números': '37', 'Um texto longo': 'o aumento da demanda', 'Qual é a unidade': 'Newton',
    'Quanto é 15%': '12',
}


def adb(*a, check=True, text=True):
    return subprocess.run(['adb', '-s', SERIAL, *a], capture_output=True, text=text, check=check,
                          encoding='utf-8' if text else None, errors='replace' if text else None).stdout


def tap(x, y, wait=0.0):
    adb('shell', 'input', 'tap', str(x), str(y))
    time.sleep(wait)


def nodes():
    adb('shell', 'uiautomator', 'dump', '/sdcard/ui.xml', check=False)
    xml = adb('shell', 'cat', '/sdcard/ui.xml', check=False)
    xml = xml[xml.find('<?xml'):]
    out = []
    for n in ET.fromstring(xml).iter('node'):
        label = (n.get('text') or '') + ' ' + (n.get('content-desc') or '')
        x1, y1, x2, y2 = map(int, re.findall(r'\d+', n.get('bounds')))
        out.append((label.strip(), (x1 + x2) // 2, (y1 + y2) // 2, n.get('clickable') == 'true'))
    return out


def find(prefix, ns=None, contains=False):
    for label, x, y, _ in ns or nodes():
        for part in label.split('\n'):
            if (prefix in part) if contains else part.strip().startswith(prefix):
                return x, y
    return None


def tap_text(prefix, wait=0.0, contains=False):
    p = find(prefix, contains=contains)
    if not p:
        raise RuntimeError(f'não achei "{prefix}" na tela')
    tap(*p, wait)


class Sampler(threading.Thread):
    """Memória (PSS) e CPU do app a cada ~2 s, enquanto a cena roda."""

    def __init__(self):
        super().__init__(daemon=True)
        self.stop = False
        self.rows = []

    def run(self):
        while not self.stop:
            pid = adb('shell', 'pidof', PKG, check=False).strip()
            if pid:
                mem = adb('shell', 'dumpsys', 'meminfo', pid, check=False)
                m = re.search(r'TOTAL PSS:\s+(\d+)', mem) or re.search(r'TOTAL\s+(\d+)', mem)
                top = adb('shell', 'top', '-b', '-n', '1', '-p', pid, '-o', '%CPU', check=False)
                cpu = [l.strip() for l in top.splitlines() if l.strip() and l.strip()[0].isdigit()]
                self.rows.append({'t': round(time.time(), 1), 'pss_kb': int(m.group(1)) if m else None,
                                  'cpu_pct': float(cpu[-1]) if cpu else None})
            time.sleep(2)


def gfx():
    txt = adb('shell', 'dumpsys', 'gfxinfo', PKG, check=False)
    keys = ['Total frames rendered', 'Janky frames', '50th percentile', '90th percentile',
            '95th percentile', '99th percentile', 'Number Missed Vsync', 'Number Slow UI thread',
            'Number Slow bitmap uploads', 'Number Slow issue draw commands']
    return {k: (re.search(re.escape(k) + r':\s*([^\n]+)', txt) or [None, None])[1] for k in keys}


def scene(name, seconds, body):
    adb('shell', 'am', 'force-stop', PKG)
    adb('shell', 'am', 'start', '-n', f'{PKG}/com.lucasdiogof.aprovaura.MainActivity')
    time.sleep(4)
    adb('shell', 'dumpsys', 'gfxinfo', PKG, 'reset', check=False)
    rec = subprocess.Popen(['adb', '-s', SERIAL, 'shell', 'screenrecord', '--bit-rate', '8000000',
                            '--time-limit', str(seconds), f'/sdcard/{name}.mp4'])
    s = Sampler()
    s.start()
    t0 = time.time()
    body()
    s.stop = True
    rec.wait(timeout=seconds + 20)
    time.sleep(1.5)
    adb('pull', f'/sdcard/{name}.mp4', str(OUT / f'{name}.mp4'))
    meta = {'cena': name, 'segundos_roteiro': round(time.time() - t0, 1), 'gfxinfo': gfx(), 'amostras': s.rows}
    (OUT / f'{name}.json').write_text(json.dumps(meta, indent=2, ensure_ascii=False), encoding='utf-8')
    print(name, 'ok')


def questoes():
    tap(540, 360, 2.5)
    plan = [True, True, True, False, False, True, True]  # acerto, ..., 3 seguidos, 2 erros
    for i, right in enumerate(plan):
        for _ in range(10):  # a próxima questão pode ainda estar entrando
            ns = nodes()
            key = next((k for k in ANSWERS if find(k, ns, contains=True)), None)
            if key:
                break
            time.sleep(0.6)
        else:
            raise RuntimeError('questão sem enunciado conhecido: ' + repr([l for l, *_ in ns][:12]))
        want = ANSWERS[key]
        if right:
            x, y = find(want, ns)
        else:
            opts = [(l, x, y) for l, x, y, c in ns if c and re.match(r'^[A-E]\b', l) and want not in l]
            _, x, y = opts[0]
        tap(x, y, 3.2)
        tap_text('Ver resultado' if i == len(plan) - 1 else 'Próxima', 1.0, contains=True)
    time.sleep(6)
    tap(990, 130, 2.5)  # rollback ao vivo: Aurudo atual...
    tap(990, 130, 4.0)  # ...e de volta ao 2.0


def conquistas():
    tap(540, 570, 6.5)
    for chip in ['streakMilestone', 'dailyGoalComplete', 'great', 'encourage']:
        p = find(chip)
        if not p:
            adb('shell', 'input', 'swipe', '900', '250', '200', '250', '300')
            time.sleep(0.8)
            p = find(chip)
        tap(*p, 6.0)


def resultado100():
    tap(540, 780, 6.0)
    adb('shell', 'input', 'keyevent', 'KEYCODE_BACK')  # sai no meio: descarta na hora
    time.sleep(2.0)


def medicao():
    adb('logcat', '-c', check=False)
    tap(540, 990, 2.0)
    tap_text('Medir', 0)
    deadline = time.time() + 240
    log = ''
    while time.time() < deadline:
        time.sleep(5)
        log = adb('logcat', '-d', '-s', 'flutter', check=False, text=True)
        if 'AURUDO_BENCH_DONE' in log:
            break
    lines = [l.split('AURUDO_BENCH ', 1)[1] for l in log.splitlines() if 'AURUDO_BENCH {' in l]
    (OUT / 'medicao_bench.jsonl').write_text('\n'.join(lines) + '\n', encoding='utf-8')
    (OUT / 'medicao_trace.log').write_text(
        '\n'.join(l for l in log.splitlines() if 'AURUDO_' in l) + '\n', encoding='utf-8')


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    runs = {'questoes': (80, questoes), 'conquistas': (40, conquistas),
            'resultado100': (14, resultado100), 'medicao': (180, medicao)}
    for name in SCENES:
        secs, body = runs[name]
        scene(name, secs, body)


if __name__ == '__main__':
    main()
