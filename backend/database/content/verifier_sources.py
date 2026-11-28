#!/usr/bin/env python3
"""Verifie que chaque question cite une page de documentation officielle qui existe
et qui contient bien le mot-cle de preuve ("preuve") lie a la bonne reponse.

Usage : python3 database/content/verifier_sources.py [langage ...]
Necessite curl et un acces reseau. Les pages sont lues une seule fois chacune.
"""
import concurrent.futures, html, json, pathlib, re, subprocess, sys

DATA = pathlib.Path(__file__).resolve().parents[1] / 'seeders' / 'data'


def telecharger(url):
    r = subprocess.run(['curl', '-sL', '-m', '40', '-A', 'Mozilla/5.0 (verification-contenu-codly)', '-w', '\n%{http_code}', url],
                       capture_output=True, text=True)
    corps, _, code = r.stdout.rpartition('\n')
    if code.strip() != '200':
        return url, None, code.strip()
    texte = re.sub(r'<(script|style)[^>]*>.*?</\1>', ' ', corps, flags=re.S | re.I)
    texte = html.unescape(re.sub(r'<[^>]+>', ' ', texte))
    return url, re.sub(r'\s+', ' ', texte).lower(), code.strip()


def main():
    langues = sys.argv[1:] or sorted(p.stem for p in DATA.glob('*.json'))
    questions = []
    for lang in langues:
        d = json.loads((DATA / f'{lang}.json').read_text(encoding='utf-8'))
        for n in d['niveaux']:
            for q in n['questions']:
                url = q.get('source') or n.get('source')
                questions.append((lang, n['titre'], q['enonce'], url, q.get('preuve')))
    urls = sorted({u for *_, u, _p in questions if u})
    print(f'{len(questions)} questions, {len(urls)} pages a lire')
    pages = {}
    with concurrent.futures.ThreadPoolExecutor(12) as ex:
        for url, texte, code in ex.map(telecharger, urls):
            pages[url] = (texte, code)
    echecs = 0
    for lang, niveau, enonce, url, preuve in questions:
        if not url:
            print(f'[SANS SOURCE] {lang}/{niveau}: {enonce}'); echecs += 1; continue
        texte, code = pages[url]
        if texte is None:
            print(f'[HTTP {code}] {url}  ({lang}: {enonce})'); echecs += 1
        elif preuve and preuve.lower() not in texte:
            print(f'[PREUVE ABSENTE] « {preuve} » introuvable dans {url}  ({lang}: {enonce})'); echecs += 1
    avec_preuve = sum(1 for q in questions if q[4])
    print(f'Termine : {echecs} probleme(s) ; {avec_preuve} questions avec preuve, {len(questions) - avec_preuve} avec page de reference du niveau seulement.')
    sys.exit(1 if echecs else 0)


main()
