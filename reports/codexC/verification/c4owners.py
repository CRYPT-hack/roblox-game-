import json, subprocess, sys
owners=json.load(open('ownership.json',encoding='utf8'))['owners']
paths=subprocess.check_output(['git','diff','--name-only','--no-renames','-z',sys.argv[1],sys.argv[2],'--']).decode().split('\0')[:-1]
assert paths
for path in paths:
    rule=max((k for k in owners if k==path or k.endswith('/') and path.startswith(k)),key=len,default=None)
    assert owners.get(rule)=='c4' and not path.endswith('.rbxl'),path
    print('OK c4',path)
print(len(paths),'changed paths, 0 violations as c4 (P-003, independent longest-prefix check)')
