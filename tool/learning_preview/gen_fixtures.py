#!/usr/bin/env python3
"""Gera tool/learning_preview/fixtures.dart a partir das sementes de Teoria e Trilhas.

  python tool/learning_preview/gen_fixtures.py
"""
import json
import os

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.normpath(os.path.join(HERE, "..", ".."))
SHEETS = os.path.join(ROOT, "tool/content/learning/out/theory_seed_final.json")
TRACKS = os.path.join(ROOT, "tool/content/learning/trails/out/tracks_seed.json")
OUT = os.path.join(HERE, "fixtures.dart")

QUOTA = {"matematica": 2, "matematica_financeira": 2, "estatistica": 3, "fisica": 1, "quimica": 1,
         "educacao_financeira": 2, "raciocinio_logico": 2, "filosofia": 7, "sociologia": 3, "historia": 1,
         "geografia": 1, "dir_consumidor": 1, "ingles": 1, "espanhol": 1, "literatura": 3, "portugues": 1,
         "informatica": 1, "atualidades": 1, "biologia": 1, "economia": 2, "banco_dados": 1}
PICK_TRACKS = ["matematica-financeira", "filosofia-enem", "direito-constitucional-fundamentos"]

# Estado inicial por etapa (posicao -> estado). 'noq' = sem questoes servaveis.
TRACK_SCRIPT = {
    "matematica-financeira": ({1: "completed", 2: "completed", 3: "in_progress", 7: "noq", 8: "locked"}, True),
    "filosofia-enem": ({17: "noq"}, False),
    "direito-constitucional-fundamentos": ({i: "completed" for i in range(1, 7)}, True),
}

# Traducoes feitas a mao (as sementes so existem em pt-BR).
TRANSLATIONS = {
    "L2-exatas_hum_ex-teo-01": {
        "en": {"title": "Quadratic function: parabola, roots and vertex", "body_md": """## Core idea

A **quadratic function** has the form $f(x) = ax^{2} + bx + c$, with $a \\neq 0$. Its graph is a **parabola**. If $a > 0$ it opens upward and the function has a **minimum**; if $a < 0$ it opens downward and the function has a **maximum**.

## Roots

The roots are the values of x where f(x) = 0. Use the quadratic formula:

- $\\Delta = b^{2} - 4ac$
- $x = (-b \\pm \\sqrt{\\Delta }) / (2a)$

The discriminant tells how many real roots exist: $\\Delta > 0$, two distinct roots; $\\Delta = 0$, one double root (the parabola touches the x axis); $\\Delta < 0$, no real roots.

Relations between roots and coefficients: **sum = -b/a** and **product = c/a**.

## Vertex

The vertex is the maximum or minimum point:

- $xv = -b / (2a)$
- $yv = -\\Delta / (4a)$

The axis of symmetry is the line x = xv. This is the fastest route in **optimization** problems (maximum profit, maximum height, maximum area).

## Worked example

Let f(x) = -x² + 6x - 5.

- Δ = 36 - 20 = 16, so the roots are x = (-6 ± 4)/(-2), that is, **x = 1 and x = 5**.
- Vertex: xv = -6/(-2) = 3 and yv = -9 + 18 - 5 = **4**.
- Since a < 0, the maximum value is **4**, reached at x = 3 (midpoint between the roots).

## Common mistakes

- Dividing by 2 only instead of the whole **2a**.
- Using Δ/(2a) instead of $\\Delta /(4a)$ for the extreme value.
- Mixing up the **maximum value** (yv) with the **point** where it occurs (xv).
- Getting the sign of b wrong when computing -b.
"""},
        "es": {"title": "Función cuadrática: parábola, raíces y vértice", "body_md": """## Idea central

Una **función cuadrática** tiene la forma $f(x) = ax^{2} + bx + c$, con $a \\neq 0$. Su gráfico es una **parábola**. Si $a > 0$ se abre hacia arriba y la función tiene un **mínimo**; si $a < 0$ se abre hacia abajo y tiene un **máximo**.

## Raíces

Las raíces son los valores de x en que f(x) = 0. Se usa la fórmula general:

- $\\Delta = b^{2} - 4ac$
- $x = (-b \\pm \\sqrt{\\Delta }) / (2a)$

El discriminante indica cuántas raíces reales existen: $\\Delta > 0$, dos raíces distintas; $\\Delta = 0$, una raíz doble (la parábola toca el eje x); $\\Delta < 0$, ninguna raíz real.

Relaciones entre raíces y coeficientes: **suma = -b/a** y **producto = c/a**.

## Vértice

El vértice es el punto máximo o mínimo:

- $xv = -b / (2a)$
- $yv = -\\Delta / (4a)$

El eje de simetría es la recta x = xv. Es el camino más rápido en problemas de **optimización** (ganancia máxima, altura máxima, área máxima).

## Ejemplo resuelto

Sea f(x) = -x² + 6x - 5.

- Δ = 36 - 20 = 16, así que las raíces son x = (-6 ± 4)/(-2), es decir, **x = 1 y x = 5**.
- Vértice: xv = -6/(-2) = 3 y yv = -9 + 18 - 5 = **4**.
- Como a < 0, el valor máximo es **4**, alcanzado en x = 3 (punto medio entre las raíces).

## Errores comunes

- Dividir solo por 2 y no por **2a** completo.
- Usar Δ/(2a) en lugar de $\\Delta /(4a)$ para el valor extremo.
- Confundir el **valor máximo** (yv) con el **punto** donde ocurre (xv).
- Equivocarse con el signo de b al calcular -b.
"""},
    },
    "L6-T-filosofia-compl-04": {
        "en": {"title": "Existentialism: freedom, anguish and responsibility", "body_md": """## Core idea

A 20th-century current centered on the **concrete existence** of the individual. For Sartre (the atheist version), 'existence precedes essence': human beings have no prior nature and define themselves through their choices.

## Concepts

- **Radical freedom**: we are 'condemned to be free'; there is no external excuse for our choices.
- **Responsibility**: when choosing, we also choose an image of humanity.
- **Anguish**: awareness of the weight of freedom.
- **Bad faith**: denying one's own freedom, pretending to be determined by roles or circumstances.
- Simone de Beauvoir, in *The Second Sex*: 'one is not born, but rather becomes, a woman'; she analyzes the female condition as socially constructed.

## Note

Existentialism has distinct strands (for example, Kierkegaard is Christian; Sartre is atheist).

## Common mistakes

Freedom in Sartre is not 'doing whatever you want without consequences': it implies responsibility and commitment.
"""},
        "es": {"title": "Existencialismo: libertad, angustia y responsabilidad", "body_md": """## Idea central

Corriente del siglo XX centrada en la **existencia concreta** del individuo. Para Sartre (versión atea), 'la existencia precede a la esencia': el ser humano no tiene una naturaleza previa y se define por sus elecciones.

## Conceptos

- **Libertad radical**: estamos 'condenados a ser libres'; no hay excusa externa para nuestras elecciones.
- **Responsabilidad**: al elegir, elegimos también una imagen de la humanidad.
- **Angustia**: conciencia del peso de la libertad.
- **Mala fe**: negar la propia libertad, fingiendo estar determinado por roles o circunstancias.
- Simone de Beauvoir, en *El segundo sexo*: 'no se nace mujer, se llega a serlo'; analiza la condición femenina como construida socialmente.

## Observación

El existencialismo tiene vertientes distintas (por ejemplo, Kierkegaard es cristiano; Sartre es ateo).

## Errores comunes

La libertad en Sartre no es 'hacer lo que uno quiera sin consecuencias': implica responsabilidad y compromiso.
"""},
    },
}


def dart(v):
    """Literal Dart de um valor JSON (const)."""
    if isinstance(v, dict):
        return "<String, Object?>{" + ", ".join(f"{dart(k)}: {dart(x)}" for k, x in v.items()) + "}"
    if isinstance(v, list):
        return "<Object?>[" + ", ".join(dart(x) for x in v) + "]"
    if isinstance(v, str):
        s = v.replace("\\", "\\\\").replace("'", "\\'").replace("$", "\\$").replace("\n", "\\n").replace("\r", "")
        return f"'{s}'"
    if v is None:
        return "null"
    return json.dumps(v)


def main():
    seed = json.load(open(SHEETS, encoding="utf-8"))
    tracks = [t for t in json.load(open(TRACKS, encoding="utf-8"))["tracks"] if t["slug"] in PICK_TRACKS]
    need = {sid for t in tracks for s in t["steps"] for sid in s["sheet_source_ids"]} | set(TRANSLATIONS)
    taken, picked = {}, []
    for r in seed:
        if r["source_id"] in need or taken.get(r["subject"], 0) < QUOTA.get(r["subject"], 0):
            taken[r["subject"]] = taken.get(r["subject"], 0) + 1
            picked.append(r)
    by_subject = {}
    for r in picked:
        by_subject.setdefault(r["subject"], []).append(r)
    sheets, slug_of = [], {}
    for subj, rows in by_subject.items():
        for i, r in enumerate(rows):
            slug_of[r["source_id"]] = r["slug"]
            sheets.append({
                "id": r["source_id"], "slug": r["slug"], "title": r["title"], "kind": r["kind"], "level": r.get("level"),
                "read_minutes": r["read_minutes"], "catalog_node_id": r["catalog_node_id"], "node_title": r["node_title"],
                "subject": subj, "order_index": i, "body_md": r["body_md"], "references": r["references"],
                "reference_date": r.get("reference_date"), "expires_at": r.get("expires_at"),
                "previous_slug": rows[i - 1]["slug"] if i else None,
                "next_slug": rows[i + 1]["slug"] if i + 1 < len(rows) else None,
                "question_count": 12, "is_read": i == 0 and subj == "filosofia", "is_favorite": i == 1 and subj == "filosofia",
                "translations": TRANSLATIONS.get(r["source_id"], {}),
            })
    out_tracks = []
    for t in tracks:
        script, enrolled = TRACK_SCRIPT[t["slug"]]
        steps = []
        for s in t["steps"]:
            slugs = [slug_of[x] for x in s["sheet_source_ids"] if x in slug_of]
            st = script.get(s["position"], "not_started")
            full = st == "completed"
            avail = 0 if st == "noq" else s["practice_target"]
            steps.append({
                "id": f"{t['slug']}-s{s['position']}", "position": s["position"], "kind": s["kind"], "title": s["title"],
                "objective": s["objective"], "state": "not_started" if st == "noq" else st, "node_ids": s["node_ids"],
                "sheet_slugs": slugs, "theory_done": full or st == "in_progress" and bool(slugs),
                "practice_target": s["practice_target"],
                "practice_answered": s["practice_target"] if full else (6 if st == "in_progress" else 0),
                "practice_available": avail, "est_minutes": s["est_minutes"],
            })
        out_tracks.append({
            "id": f"trk-{t['slug']}", "slug": t["slug"], "title": t["title"], "description": t["description"],
            "subjects": t["subjects"], "category": t["category"], "est_minutes": t["est_minutes"],
            "objectives": t["objectives"], "enrolled": enrolled, "steps": steps, "translations": t["translations"],
        })
    with open(OUT, "w", encoding="utf-8", newline="\n") as f:
        f.write("// GERADO por gen_fixtures.py; nao editar a mao.\n// ignore_for_file: lines_longer_than_80_chars\n\n")
        f.write(f"const kSheetFixtures = {dart(sheets).replace('<Object?>[', '<Map<String, Object?>>[', 1)};\n\n")
        f.write(f"const kTrackFixtures = {dart(out_tracks).replace('<Object?>[', '<Map<String, Object?>>[', 1)};\n")
    print(f"{len(sheets)} fichas, {len(out_tracks)} trilhas -> {OUT}")


if __name__ == "__main__":
    main()
