"""Run the local hybrid acceptance test on four temporary APFS clones."""
from pathlib import Path
import os
import subprocess
import tempfile
import time

os.umask(0o077)
os.chdir(Path(__file__).resolve().parents[1])
binary = Path('dist/QuadBlocks.app/Contents/MacOS/QuadBlocksDesktop')
seed = Path('.build/seed.raw')
if not binary.is_file() or not seed.is_file():
    raise SystemExit('先运行 prepare.command 和 build.command')
subprocess.run(['swiftc','Tests/Footprint.swift','-o','.build/footprint'],check=True)
with tempfile.TemporaryDirectory(prefix='qb-', dir='/tmp') as tmp:
    for slot in range(1, 5):
        disk = Path(tmp)/str(slot)/'disk.raw'
        disk.parent.mkdir()
        subprocess.run(['cp','-c',seed,disk],check=True)
    with tempfile.NamedTemporaryFile(dir='.build',prefix='live-',suffix='.log',delete=False) as log:
        print(log.name, flush=True)
        with subprocess.Popen([binary,'--measure'], env=dict(os.environ,QB_RUN=tmp), stdout=log) as app:
            while app.poll() is None:
                children = subprocess.run(['pgrep','-P',str(app.pid)],capture_output=True,text=True).stdout.split()
                usage = subprocess.check_output(['.build/footprint', str(app.pid), *children])
                os.write(log.fileno(), b'footprint ' + usage)
                time.sleep(5)
    result = [s for s in Path(log.name).read_text().splitlines() if s.startswith('RESULT ')]
    print(*result)
    if app.returncode or not result or not result[-1].startswith('RESULT PASS '):
        raise SystemExit('四窗未达标，请看日志')
