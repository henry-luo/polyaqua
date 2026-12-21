"""Run inside a separate release checkout. Never copy the source tree into the release."""
import csv
import json
import os
from pathlib import Path
import subprocess
import sys
import tempfile
from concurrent.futures import ThreadPoolExecutor

source = Path(sys.argv[1]).resolve()
out = Path(sys.argv[2]).resolve()
out.mkdir(parents=True, exist_ok=True)
tools = Path(__file__).parent
rows = list(csv.DictReader((source / 'aqua/LOD.tsv').open(), delimiter='\t'))
ids = [r['id'] for r in rows if r['kind'] not in ('sand','vent') and not r['id'].startswith('habitat/')]
others = [r['id'] for r in rows if r['id'] not in ids]
others.append('habitat-fauna/barramundi')
if '--tank' in sys.argv:
    ids = []
    others = [key for key in others if key.startswith(('habitat/', 'habitat-fauna/'))]
scratch = source / 'aqua/temp'
prefix = source.name.upper()
scratch.mkdir(exist_ok=True)

def run(batch):
    with tempfile.TemporaryDirectory(dir=out) as tmp:
        env = dict(os.environ, MEMTRACK_MODE='OFF', LAMBDA_TEMP_DIR=tmp, LAMBDA_LOG_DIR=tmp,
                   POLYAQUA_IDS=json.dumps(batch), POLYAQUA_OUT=str(out)+'/', **{
                       # The checkout's scripts read these under its own folder name.
                       prefix + '_CORAL_ROOT': '../coral/', prefix + '_SERENITY_ROOT': '../serenity/',
                       prefix + '_AQUA_LOD': 'auto'})
        proc = subprocess.run(['tools/lambda.sh','run','--no-log',script.name],
                              cwd=source / 'aqua',env=env,capture_output=True,text=True)
        missing = [key for key in batch if not (out / (key.replace('/','--')+'.json')).exists()]
        if proc.returncode or missing:
            raise RuntimeError((batch,missing,proc.stdout[-900:],proc.stderr[-900:]))
        return len(batch)

for file,keys in [('export.ls',ids), ('scenery.ls',others)]:
    if not keys or (len(sys.argv)>3 and sys.argv[3] not in (file, "--tank")): continue
    with tempfile.NamedTemporaryFile(dir=scratch, suffix='.ls', prefix='export_') as script:
        script.write((tools/file).read_bytes())
        script.flush()
        with ThreadPoolExecutor(max_workers=4) as pool:
            count = 0
            for n in pool.map(run, [keys[i:i+6] for i in range(0,len(keys),6)]):
                count += n
                print(file,count, '/',len(keys),flush=True)
