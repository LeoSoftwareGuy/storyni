import sys, os
from fontTools.ttLib import TTFont
from fontTools.merge import Merger, Options
base='/home/claude/fn/node_modules/@fontsource'
jobs={
 'FieldHand-Caveat-500':('caveat','caveat',500,['latin','latin-ext','cyrillic']),
 'FieldHand-Caveat-700':('caveat','caveat',700,['latin','latin-ext','cyrillic']),
 'FieldPencil-Neucha-400':('neucha','neucha',400,['latin','cyrillic']),
 'FieldLabel-PlexMono-500':('ibm-plex-mono','ibm-plex-mono',500,['latin','latin-ext','cyrillic']),
 'FieldStamp-Oswald-600':('oswald','oswald',600,['latin','latin-ext','cyrillic']),
}
for out,(pkg,stem,w,subs) in jobs.items():
    paths=[]
    for s in subs:
        p=f'{base}/{pkg}/files/{stem}-{s}-{w}-normal.woff2'
        if os.path.exists(p):
            f=TTFont(p); f.flavor=None; tp=f'/tmp/{stem}-{s}-{w}.ttf'; f.save(tp); paths.append(tp)
    m=Merger(options=Options(drop_tables=['vhea','vmtx']))
    try:
        font=m.merge(paths)
    except Exception as e:
        print('merge fail',out,e); font=TTFont(paths[0])
    font.save(f'/home/claude/fn/fonts/{out}.ttf')
    font.flavor='woff2'; font.save(f'/home/claude/fn/fonts/{out}.woff2')
    cm=font.getBestCmap(); print(out, 'Ж' in map(chr,cm), 'é' in map(chr,cm), len(cm))
