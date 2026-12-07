"""Merges the First Snow prototype's woff2 subsets (latin + cyrillic) into
one TTF per face for the app (#508). Needs fontTools and brotli.
Run from the repo root: python docs/design/first-snow/tools/mergefonts.py"""
import os, tempfile
from fontTools.ttLib import TTFont
from fontTools.merge import Merger, Options

SRC = 'docs/design/first-snow/first-snow-prototype/fonts'
OUT = 'assets/fonts'
JOBS = {
    'FirstSnowHand-Pangolin-400': 'pangolin-{s}-400-normal',
    'FirstSnowMarker-Caveat-600': 'caveat-{s}-600-normal',
    'FirstSnowSerif-CormorantGaramond-500': 'cormorant-garamond-{s}-500-normal',
    'FirstSnowSerif-CormorantGaramond-500-Italic': 'cormorant-garamond-{s}-500-italic',
    'FirstSnowCaps-CormorantSC-500': 'cormorant-sc-{s}-500-normal',
    'FirstSnowMono-PTMono-400': 'pt-mono-{s}-400-normal',
}
tmp = tempfile.mkdtemp()
for out, stem in JOBS.items():
    paths = []
    for s in ['latin', 'cyrillic']:
        f = TTFont(os.path.join(SRC, stem.format(s=s) + '.woff2'))
        f.flavor = None
        p = os.path.join(tmp, stem.format(s=s) + '.ttf')
        f.save(p)
        paths.append(p)
    font = Merger(options=Options(drop_tables=['vhea', 'vmtx'])).merge(paths)
    font.save(os.path.join(OUT, out + '.ttf'))
    cm = font.getBestCmap()
    print(out, 'Ж' in map(chr, cm), 'é' in map(chr, cm), len(cm))
