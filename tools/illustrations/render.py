import json
exec(open('extra.py').read())
json.dump({k:'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 120 120" width="360" height="360">'+v+'</svg>' for k,v in I.items()},open('svgs.json','w'))
