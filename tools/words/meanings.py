"""Builds game/words/meanings.txt: a short meaning for every accepted word that has one.
python3 -I tools/words/meanings.py <WordNet dict folder>
The meanings in simple1-4.txt were written for this game and come first. The rest are Princeton WordNet 3.1.
A word with no meaning in either is left out, and the game then says so. Nothing is made up."""
import re, sys, collections
W = sys.argv[1] + '/'
words = open('game/words/words.txt').read().split(); have = set(words)
simple = {}
for i in '1234':
    for l in open(f'tools/words/simple{i}.txt'):
        k, v = l.rstrip('\n').split(':', 1); simple[k] = v
# meanings that are not for children are skipped; the next sense is used instead
RUDE = re.compile(r'slur|offensive|disparag|derogat|obscen|vulgar|ethnic|insult|sexual|\bsex\b|prostitut|genital|intercourse|masturbat|erotic|homosex|lesbian|narcotic|cocaine|heroin|marijuana|buttock|penis|vagina|vulva|breast|copulat|semen|\burin|excret|feces|faeces|defecat|suicid|\brape|\bnude|naked|orgasm|libid|lust|drunk|intoxicat|alcohol|\bdrug|contempt|testic|scrot|uter|menstru|\bbomb|murder|execut|tortur|\bkill|\bcorpse|condom|contracept|abort|slave|\bNazi|\bnegro|\banus|\brectum|fecal|\bliquor|\bopium', re.I)
senses = collections.defaultdict(list)
files = {p: open(W + 'data.' + p, 'rb').read() for p in ('noun', 'verb', 'adj', 'adv')}
cnt = {}
for l in open(W + 'index.sense', encoding='latin1'):
    k, off, _, c = l.split(); w = k.split('%')[0]; p = {'1': 'noun', '2': 'verb', '3': 'adj', '4': 'adv', '5': 'adj'}[k.split('%')[1][0]]
    cnt[w, p, int(off)] = int(c)
for p in files:
    for l in open(W + 'index.' + p, encoding='latin1'):
        if l[0] == ' ': continue
        f = l.split(); w = f[0]
        if not re.fullmatch('[a-z]{2,12}', w): continue
        n = int(f[2])
        for i, o in enumerate(f[-n:]): senses[w].append((-cnt.get((w, p, int(o)), 0), i, 'noun verb adj adv'.split().index(p), p, int(o)))
def short(g):
    g = g.split('; "')[0].split(' "')[0].strip(' ;'); g = re.sub(r'\s*\([^)]*\)\s*', ' ', g).strip(' ;:,')
    if len(g) > 100: g = re.split(r'; |--', g)[0].strip(' ;:,')
    if len(g) > 118:
        c = g[:118]; k = max(c.rfind(', '), c.rfind(' that '), c.rfind(' which '), c.rfind(' and ')); g = c[:k] if k > 50 else ''
    return g.strip(' ,;:')
def base(w, only=None):
    hit = False
    for s in sorted(senses.get(w, [])):
        if only and s[3] not in only: continue
        d = files[s[3]]; e = d.index(b'\n', s[4]); line = d[s[4]:e].decode('latin1'); a, g = line.split(' | ', 1); f = a.split()
        # skip senses that are only a proper name
        cap = [f[4 + 2 * i] for i in range(int(f[3], 16)) if f[4 + 2 * i].lower().split('(')[0] == w]
        if cap and cap[0][0].isupper(): continue
        if RUDE.search(g): hit = True; continue
        g = short(g)
        if g and len(g) > 3: return g
    return None
exc = collections.defaultdict(list)
for p in files:
    for l in open(W + p + '.exc'):
        f = l.split(); exc[f[0]] += f[1:]
RULES = [('ies', 'y'), ('es', ''), ('s', ''), ('ied', 'y'), ('ed', ''), ('ed', 'e'), ('ing', ''), ('ing', 'e'), ('ier', 'y'), ('iest', 'y'), ('er', ''), ('er', 'e'), ('est', ''), ('est', 'e'), ('men', 'man')]
def us(w):      # the American spelling WordNet may keep the meaning under
    out = [w]
    for a, b in [('our', 'or'), ('ise', 'ize'), ('isi', 'izi'), ('yse', 'yze'), ('ysi', 'yzi'), ('ogue', 'og'), ('lled', 'led'), ('lling', 'ling'), ('ller', 'ler'), ('ae', 'e'), ('oe', 'e'), ('ence', 'ense')]:
        if a in w: out.append(w.replace(a, b))
    if w.endswith('re'): out.append(w[:-2] + 'er')
    if w.endswith('res'): out.append(w[:-3] + 'ers')
    if w.endswith('red'): out.append(w[:-3] + 'ered')
    return out
memo = {}
def look(w, only=None):
    k = (w, only)
    if k not in memo: memo[k] = simple.get(w) or base(w, only)
    return memo[k]
def lemmas(w):
    out = [(x, None) for x in exc.get(w, [])]
    for a, b in RULES:
        if w.endswith(a) and len(w) - len(a) >= 2:
            s = w[:-len(a)] + b; o = ('verb',) if a in ('ied', 'ed', 'ing') else ('adj', 'adv') if a in ('ier', 'iest', 'er', 'est') else None; out.append((s, o))
            if b == '' and a in ('ed', 'ing', 'er', 'est') and len(s) > 2 and s[-1] == s[-2]: out.append((s[:-1], o))
    return out
out = {}
for w in words:
    if w in simple: out[w] = simple[w]; continue
    done = False
    ex = exc.get(w, [])
    for v in us(w):
        g = None if ex else look(v)
        if g: out[w] = g; done = True; break
        for b, o in lemmas(v):
            g = look(b, o)
            if g: out[w] = f'({b}) {g}'; done = True; break
        if done: break
    if not done:
        g = base(w)
        if g: out[w] = g
if __name__ == '__main__':
    open('game/words/meanings.txt', 'w').write('\n' + '\n'.join(f'{w}\t{out[w]}' for w in sorted(out)) + '\n')
    miss = [w for w in words if w not in out]
    print(len(out), 'meanings,', len(miss), 'without'); import random; random.seed(2); print(random.sample(miss, 60))
    for w in random.sample(sorted(out), 25): print('  ', w, '|', out[w])
