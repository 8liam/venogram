# Rewrites the ffi symbol list in app/package.blood from the extern services in app/*.blood.
import re,glob
s=set()
for f in glob.glob('app/*.blood'):
    if f.endswith('package.blood'): continue
    t=open(f).read()
    for m in re.finditer(r'extern service \w+ \{(.*?)\n\}',t,re.S):
        b=m[1]
        s|=set(re.findall(r'@objc(?:_class|_super)?\("([^"]+)"\)',b))|set(re.findall(r'= "([^"]+)"',b))|set(re.findall(r'@c_symbol\("([^"]+)"\)',b))
        if '@indirect' in b: s.add('@indirect')
        if '@objc_block' in b: s.add('_Block_copy')
rows=[];line='           '
for x in sorted(s,key=str.lower):
    q=f' "{x}",'
    if len(line+q)>150: rows.append(line);line='           '
    line+=q
rows.append(line)
p='app/package.blood';t=open(p).read()
t=re.sub(r'symbols: \[.*?\n        \]',lambda _: 'symbols: [\n'+'\n'.join(rows)+'\n        ]',t,flags=re.S)
open(p,'w').write(t); print(len(s),'symbols')
