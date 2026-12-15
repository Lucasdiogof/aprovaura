"""SQLite: fontes, itens (checkpoint por item), memoria de traducao (TM), consumo de quota."""
import hashlib
import json
import sqlite3
import threading
import time

SCHEMA = """
create table if not exists sources(kind text, id text, subject text, version int, src_hash text, fields text,
  primary key(kind,id));
create table if not exists items(kind text, id text, lang text, subject text, version int,
  src_hash text,        -- hash da fonte da qual a traducao saiu (null = traducao existente nao verificavel)
  status text,          -- pending|done|review|error|existing|stale
  origin text,          -- provedor ou 'existing:<fonte>'
  fields text, problems text, tries int default 0, chars int default 0, updated real, exported text,
  primary key(kind,id,lang));
create index if not exists items_status on items(status, kind, lang);
create table if not exists tm(key text primary key, lang text, src text, tgt text, origin text, created real);
create table if not exists prod(kind text, id text, lang text, primary key(kind,id,lang));  -- o que ja esta no Supabase (leitura)
create table if not exists batches(id text primary key, kind text, created real, state text, manifest text);  -- pacotes GPT
create table if not exists batch_items(batch text, id text, kind text, k int, state text, primary key(batch,k));
create table if not exists usage(provider text, period text, chars int default 0, requests int default 0,
  primary key(provider,period));
"""


def sha(s):
    return hashlib.sha256(s.encode('utf-8')).hexdigest()


def canon(fields):
    return json.dumps(fields, ensure_ascii=False, sort_keys=True)


def src_hash(fields):
    return sha(canon(fields))


def legacy_hash(kind, fields):
    """Regra das rodadas R01-R06 de fichas: sha256(titulo + '\\n' + corpo)."""
    return 'legacy:' + sha(fields.get('title', '') + '\n' + fields.get('body_md', '')) if kind == 'sheet' else None


class Store:
    def __init__(self, path):
        self.db = sqlite3.connect(path, check_same_thread=False, isolation_level=None, timeout=60)
        self.db.execute('pragma journal_mode=wal')
        self.db.executescript(SCHEMA)
        self.lock = threading.RLock()

    def q(self, sql, args=()):
        with self.lock:
            return self.db.execute(sql, args).fetchall()

    def x(self, sql, args=()):
        with self.lock:
            return self.db.execute(sql, args)

    # ---- fontes e itens ----
    def ingest(self, rec, langs):
        """Registra a fonte e cria itens pendentes. Traducao existente com fonte alterada vira 'stale'."""
        f, h = rec['fields'], src_hash(rec['fields'])
        self.x('insert or replace into sources values(?,?,?,?,?,?)',
               (rec['kind'], rec['id'], rec.get('subject', ''), rec.get('version', 1), h, canon(f)))
        for lang in langs:
            row = self.q('select src_hash,status from items where kind=? and id=? and lang=?',
                         (rec['kind'], rec['id'], lang))
            if not row:
                self.x('insert into items(kind,id,lang,subject,version,src_hash,status,updated) values(?,?,?,?,?,?,?,?)',
                       (rec['kind'], rec['id'], lang, rec.get('subject', ''), rec.get('version', 1), h, 'pending', time.time()))
                continue
            old, st = row[0]
            if st == 'pending' or old is None or old in (h, legacy_hash(rec['kind'], f)):
                self.x('update items set subject=?, version=? where kind=? and id=? and lang=?',
                       (rec.get('subject', ''), rec.get('version', 1), rec['kind'], rec['id'], lang))
            else:  # fonte mudou desde a traducao
                self.x("update items set status='stale', problems=? where kind=? and id=? and lang=?",
                       (json.dumps([{'sev': 'error', 'msg': 'fonte alterada apos a traducao'}]), rec['kind'], rec['id'], lang))

    def seed(self, kind, id_, lang, fields, origin, hsrc=None, subject='', version=1):
        """Traducao existente (autoridade maxima: nunca sobrescrita por MT)."""
        self.x('insert or replace into items(kind,id,lang,subject,version,src_hash,status,origin,fields,updated) '
               "values(?,?,?,?,?,?,'existing',?,?,?)",
               (kind, id_, lang, subject, version, hsrc, 'existing:' + origin, canon(fields), time.time()))

    def set_result(self, kind, id_, lang, status, origin, fields, problems, chars, hsrc):
        self.x('update items set status=?, origin=?, fields=?, problems=?, chars=?, src_hash=?, tries=tries+1, updated=? '
               'where kind=? and id=? and lang=?',
               (status, origin, canon(fields) if fields is not None else None, json.dumps(problems, ensure_ascii=False),
                chars, hsrc, time.time(), kind, id_, lang))

    def pending(self, kinds, langs, statuses=('pending', 'error'), max_tries=3, limit=None):
        ph = lambda n: ','.join('?' * n)
        sql = ('select i.kind,i.id,i.lang,i.subject,s.fields,s.version,s.src_hash from items i join sources s '
               'on s.kind=i.kind and s.id=i.id where i.status in (%s) and i.tries<? and i.kind in (%s) and i.lang in (%s) '
               'order by i.subject,i.kind,i.id' % (ph(len(statuses)), ph(len(kinds)), ph(len(langs))))
        r = self.q(sql + (' limit %d' % limit if limit else ''), (*statuses, max_tries, *kinds, *langs))
        return [dict(kind=a, id=b, lang=c, subject=d, fields=json.loads(e), version=v, src_hash=h) for a, b, c, d, e, v, h in r]

    # ---- TM ----
    def tm_get(self, key):
        r = self.q('select tgt from tm where key=?', (key,))
        return r[0][0] if r else None

    def tm_put(self, key, lang, src, tgt, origin):
        self.x('insert or ignore into tm values(?,?,?,?,?,?)', (key, lang, src, tgt, origin, time.time()))

    # ---- quota ----
    def usage(self, provider, period):
        r = self.q('select chars from usage where provider=? and period=?', (provider, period))
        return r[0][0] if r else 0

    def usage_add(self, provider, period, chars):
        self.x('insert into usage values(?,?,?,1) on conflict(provider,period) do update set '
               'chars=chars+excluded.chars, requests=requests+1', (provider, period, chars))

    def reserve(self, provider, period, chars, limit):
        """Atomico: so reserva se couber no limite gratuito. Retorna False caso contrario."""
        with self.lock:
            if limit is not None and self.usage(provider, period) + chars > limit:
                return False
            self.usage_add(provider, period, chars)
            return True

    def refund(self, provider, period, chars):
        self.x('update usage set chars=max(0,chars-?), requests=max(0,requests-1) where provider=? and period=?',
               (chars, provider, period))
