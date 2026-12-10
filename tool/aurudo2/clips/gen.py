"""Gera um HTML HyperFrames por clipe do Aurudo 2.0 (fundo transparente, 640x720).

Todo clipe começa e termina na mesma pose de repouso (de frente, rosto neutro,
pés no mesmo ponto). Por isso qualquer clipe emenda em qualquer outro com um
fade curto, a técnica que o Enxovaly usa.

Uso: python gen.py   (depois: render.py)
"""
import os

W, H = 640, 720
X, Y, SCALE = 320, 700, 0.44

# nome: (duração renderizada em s, agenda JS usando `au`)
CLIPS = {
    # idle base: só respiração e piscar, perto do repouso (3,2 s + 0,6 s de fecho do loop)
    'idle': (3.8, """
      au.emotion('neutral', { at: 0, duration: 0 });
    """),
    # variações sorteadas entre loops do idle (começam e terminam no repouso)
    'idle_look': (2.4, """
      au.emotion('neutral', { at: 0, duration: 0 });
      au.lookAt({ x: X - 260, y: Y - 330 }, { at: 0.2, duration: 0.45 });
      au.emotion('curious', { at: 0.3, duration: 0.4 });
      au.lookAt('camera', { at: 1.4, duration: 0.4 });
      au.emotion('neutral', { at: 1.5, duration: 0.4 });
    """),
    'idle_tilt': (2.4, """
      au.emotion('neutral', { at: 0, duration: 0 });
      au.tiltHead(4, { at: 0.1, duration: 1.8 });
      au.emotion('happy', { at: 0.3, duration: 0.5, intensity: 0.5 });
      au.emotion('neutral', { at: 1.6, duration: 0.5 });
    """),
    'greet': (3.4, """
      au.emotion('neutral', { at: 0, duration: 0 });
      au.emotion('happy', { at: 0.15, duration: 0.3 });
      au.wave({ at: 0.25, duration: 2.3 });
      au.emotion('laughing', { at: 0.9, duration: 0.3 });
      au.emotion('happy', { at: 2.0, duration: 0.4 });
      au.emotion('neutral', { at: 2.9, duration: 0.4 });
    """),
    'correct': (3.6, """
      au.emotion('neutral', { at: 0, duration: 0 });
      au.celebrate({ at: 0.05, duration: 3.0, burst: false });
      au.emotion('neutral', { at: 3.15, duration: 0.4 });
    """),
    'wrong': (3.8, """
      au.emotion('neutral', { at: 0, duration: 0 });
      au.emotion('worried', { at: 0.1, duration: 0.35, intensity: 0.7 });
      au.tiltHead(7, { at: 0.15, duration: 1.4 });
      au.emotion('happy', { at: 1.3, duration: 0.45, intensity: 0.8 });
      au.nod({ at: 1.45, duration: 0.7 });
      au.emotion('motivated', { at: 2.0, duration: 0.35 });
      au.thumbsUp({ at: 1.9, duration: 1.3 });
      au.emotion('neutral', { at: 3.3, duration: 0.45 });
    """),
    # farmAura: entrada 0..0,8 | loop 0,8..4,6 (2 ciclos de 1,9 s) | saída 8,4..9,6
    'farm': (9.6, """
      au.emotion('neutral', { at: 0, duration: 0 });
      au.farmAura({ at: 0, duration: 9.2, cycleDuration: 1.9, enterDuration: 0.8, exitDuration: 0.8 });
      au.emotion('neutral', { at: 9.0, duration: 0.4 });
    """),
}

TPL = """<!doctype html>
<html lang="pt-BR">
  <head>
    <meta charset="UTF-8" />
    <meta name="viewport" content="width={W}, height={H}" />
    <script src="https://cdn.jsdelivr.net/npm/gsap@3.15.0/dist/gsap.min.js"></script>
    <script src="assets/aurudo-engine/rig/rig-data.js"></script>
    <script src="assets/aurudo-engine/aurudo.js"></script>
    <style>
      * {{ margin:0; padding:0; box-sizing:border-box; }}
      html, body {{ width:{W}px; height:{H}px; overflow:hidden; background:transparent; }}
      #root {{ position:relative; width:{W}px; height:{H}px; overflow:hidden; }}
      #stage {{ position:absolute; inset:0; }}
    </style>
  </head>
  <body>
    <div id="root" data-composition-id="main" data-start="0" data-duration="{D}" data-width="{W}" data-height="{H}">
      <div id="stage"></div>
    </div>
    <script>
      window.__timelines = window.__timelines || {{}};
      const X = {X}, Y = {Y};
      const tl = gsap.timeline({{ paused: true }});
      const au = new Aurudo(document.getElementById("stage"), {{ x: X, y: Y, scale: {S}, facing: 1, seed: 7 }});
      {BODY}
      au.attach(tl, 0, {D});
      au.render(0);
      window.__timelines["main"] = tl;
    </script>
  </body>
</html>
"""

if __name__ == '__main__':
    here = os.path.dirname(os.path.abspath(__file__))
    for name, (dur, body) in CLIPS.items():
        html = TPL.format(W=W, H=H, X=X, Y=Y, S=SCALE, D=dur, BODY=body.strip())
        with open(os.path.join(here, f'{name}.html'), 'w', encoding='utf-8') as f:
            f.write(html)
        print('ok', name, dur)
