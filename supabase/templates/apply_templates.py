"""Valida e (com --apply) envia os templates/assuntos de e-mail ao Supabase de PRODUÇÃO via Management API.
Só toca as chaves mailer_templates_*_content e mailer_subjects_*; remetente, SMTP e segurança ficam como estão.
O PAT vem do cofre local (nunca é impresso). Uso: python apply_templates.py [--apply]"""
import json
import os
import re
import subprocess
import sys
import urllib.request

REF = 'cesuqfgrtcitatxvokez'
here = os.path.dirname(os.path.abspath(__file__))
meta = json.load(open(os.path.join(here, 'subjects.json'), encoding='utf-8'))

payload = {}
for cfg, fname in meta['files'].items():
    html = open(os.path.join(here, fname), encoding='utf-8').read()
    subj = meta['subjects'][cfg]
    # validações: blocos balanceados, sem código/link no assunto, logo e rodapé presentes
    opens = len(re.findall(r'\{\{\s*if ', html)); ends = len(re.findall(r'\{\{\s*end\s*\}\}', html))
    assert opens == ends, (fname, opens, ends)
    assert '.Token' not in subj and '.ConfirmationURL' not in subj, ('segredo no assunto', cfg)
    assert 'aprovaura-mark.png' in html and 'Lucksrei Systems' in html, fname
    payload[f'mailer_templates_{cfg}_content'] = html
    payload[f'mailer_subjects_{cfg}'] = subj
print('validado:', len(meta['files']), 'templates;', len(payload), 'chaves')

if '--apply' in sys.argv:
    pat = subprocess.check_output(['powershell', '-NoProfile', '-ExecutionPolicy', 'Bypass', '-File',
        os.path.expandvars(r'%USERPROFILE%\.config\claude-secrets\vault.ps1'), 'get', '--service', 'supabase',
        '--project', 'aprovaura', '--environment', 'production', '--purpose', 'pat'], text=True).strip().splitlines()[-1]
    req = urllib.request.Request(f'https://api.supabase.com/v1/projects/{REF}/config/auth', method='PATCH',
        data=json.dumps(payload).encode('utf-8'),
        headers={'Authorization': 'Bearer ' + pat, 'Content-Type': 'application/json', 'User-Agent': 'curl/8'})
    print('PATCH', urllib.request.urlopen(req).status)
