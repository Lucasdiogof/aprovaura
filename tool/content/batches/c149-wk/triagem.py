import collections
import glob
import hashlib
import json
import pathlib
import re
import subprocess
import unicodedata

ROOT = pathlib.Path("extracted/Done")
def digest(path):
    return hashlib.file_digest(path.open("rb"), "sha256").hexdigest()

def text_pages(path):
    return subprocess.check_output(["pdftotext", "-layout", path, "-"]).decode().split("\f")

def answers(block):
    rows = [line.split() for line in block.splitlines() if line.strip()]
    result = {}
    for numbers, letters in zip(rows, rows[1:]):
        if len(numbers) < 5 or len(numbers) != len(letters):
            continue
        if all(token.isdigit() for token in numbers):
            result.update(zip(map(int, numbers), letters))
    return result

def normalize(text):
    return "".join(c for c in unicodedata.normalize("NFKD", text.lower()) if c.isascii() and c.isalnum())

keys = collections.defaultdict(list)
for path in sorted(ROOT.glob("*GABARITO OFICIAL*PINDORAMA*.pdf")):
    for page, content in enumerate(text_pages(path), 1):
        parts = re.split(r"CARGO:\s*(\d{3})\s*[^\n]*\n[\s\S]*?PROVA\s*0?([12])\b", content)
        for code, variant, block in zip(parts[1::3], parts[2::3], parts[3::3]):
            if variant == "1":
                keys[code].append((path, page, answers(block)))

import fitz
items = []
counts = collections.Counter()
for path in sorted(ROOT.glob("20260713*PROVA 01.pdf")):
    code = path.name.split("_")[2][:3]
    if len(keys[code]) != 1:
        counts["cadernos_sem_chave_univoca"] += 1
        continue
    keyfile, keypage, key = keys[code][0]
    chunks = []
    starts = []
    offset = 0
    for index, page in enumerate(fitz.open(path)):
        if index < 2:
            continue
        for x0, x1 in ((0, page.rect.width/2), (page.rect.width/2, page.rect.width)):
            clip = fitz.Rect(x0, 90, x1, 810)
            chunk = page.get_text(clip=clip, sort=True)
            chunks.append(chunk)
            starts.append((offset, index + 1))
            offset += len(chunk) + 1
    text = "\n".join(chunks)
    markers = list(re.finditer(r"(?im)^\s*Questão\s+(\d{2})\s*$", text))
    for idx, match in enumerate(markers):
        number = int(match.group(1))
        counts["pindorama_extraidas"] += 1
        letter = key.get(number, "")
        if letter not in {"A","B","C","D"}:
            counts["pindorama_anuladas_ou_chave_ausente"] += 1
            continue
        end = markers[idx+1].start() if idx+1 < len(markers) else len(text)
        body = text[match.end():end].strip()
        parts = re.split(r"(?im)^\s*([a-d])\)\s*", body)
        if [x.lower() for x in parts[1::2]] != list("abcd") or any(not x.strip() for x in parts[::2]):
            counts["pindorama_estrutura_incompleta"] += 1
            continue
        page = max(p for pos,p in starts if pos <= match.start())
        items.append(dict(source_key=f"CONSULPAM-PINDORAMA-2026-{code}-P01-Q{number:03}",
                          prompt=parts[0].strip(), options=[p.strip() for p in parts[2::2]],
                          correct_index="ABCD".index(letter), source_file=path.name,
                          source_pages=[page], answer_key_file=keyfile.name, answer_key_page=keypage,
                          source_sha256=digest(path), answer_key_sha256=digest(keyfile)))

epe_key = ROOT / "Gabarito_Definitivo_EPE-GEST.pdf"
epe_pages = text_pages(epe_key)
checkpoint = json.load(open(glob.glob("upload/*.json")[0]))
for item in checkpoint["questions"]:
    counts["epe_checkpoint"] += 1
    page = item["answer_key_page"]
    question = int(item["source_key"].rsplit("Q",1)[1])
    sections = re.split(r"(?i)\bTIPO\s+[12]\b", epe_pages[page-1], maxsplit=2)
    answer = answers(sections[1]).get(question) if len(sections) >= 2 else None
    if (digest(ROOT / item["source_file"]) != item["source_sha256"]
        or len(item["options"]) != 5 or answer != "ABCDE"[item["correct_index"]]):
        counts["epe_divergencias"] += 1
        continue
    item["checkpoint_answer_key_sha256"] = item["answer_key_sha256"]
    item["answer_key_sha256"] = digest(epe_key)
    items.append(item)

json.dump(items, open("c149_candidates.json","w"), ensure_ascii=False)
seen = set()
payload = []
for item in items:
    norm = normalize(item["prompt"])
    if norm in seen:
        counts["duplicatas_exatas_no_inventario"] += 1
        continue
    seen.add(norm)
    payload.append([item["source_key"], norm])
counts["enviadas_para_comparacao"] = len(payload)
json.dump(payload, open("c149_fingerprints.json","w"), ensure_ascii=False)
json.dump(counts, open("c149_counts.json","w"), ensure_ascii=False)
print(counts)
