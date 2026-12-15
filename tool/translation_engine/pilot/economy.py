"""Modelo de economia de tokens de IA: traducao direta (Claude/GPT) x engine local + revisao SO das excecoes.
Uso: python economy.py <chars_por_idioma> <frac_itens_sinalizados> <frac_texto_enviado_por_item_sinalizado> [chars_por_token=3.6]
Premissas explicitas (ajuste conforme medido):
 direta : 1 chamada por lote com os dois idiomas -> entrada = fonte; saida = EN + ES (~1.1x fonte cada, em tokens)
 engine : revisor recebe fonte + rascunho dos trechos sinalizados e devolve so a correcao (saida ~ 1x trecho), por idioma
 fixo   : instrucoes/prompt por lote de excecoes (~600 tokens por 20 trechos)"""
import sys

chars, f, g = float(sys.argv[1]), float(sys.argv[2]), float(sys.argv[3])
cpt = float(sys.argv[4]) if len(sys.argv) > 4 else 3.6
src = chars / cpt
direct = src + 2 * 1.1 * src
sent = src * f * g                     # trecho-fonte enviado por idioma
engine = 2 * (sent + 1.1 * sent + 1.1 * sent) + 2 * (sent / 400) * 30   # fonte + rascunho + correcao, + prompts
print('tokens fonte/idioma: %.2fM | direta: %.2fM | engine (IA cara): %.2fM | economia: %.1f%%' % (
    src / 1e6, direct / 1e6, engine / 1e6, 100 * (1 - engine / direct)))
