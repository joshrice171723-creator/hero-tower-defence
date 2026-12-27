from pathlib import Path
import re,json
d=Path("work/towers/headless")
for k in ['Engine','Layout']:
 text=Path('work/compiled',k+'.luau').read_text()
 text=re.sub(r'local \w+\s*=\s*game:GetService\("ReplicatedStorage"\)\.Shared\s*\n','',text)
 text=re.sub(r'require\((?:script\.Parent|S|Shared|game:GetService\("ReplicatedStorage"\)\.Shared)\.(\w+)\)',r'require("./\1")',text)
 (d/(k+'.luau')).write_text(text)
(d/'Positions.luau').write_text('return '+Path('work/towers/final.json').read_text().replace('[','{').replace(']','}'))
