"""Build a pinned OmniJev v1.1 runtime for Apple silicon."""
import hashlib
from pathlib import Path
import subprocess
import sys

revision = "5da4b5c4cd5cc2acb96d18beecbdf5972231ef1b"
root = Path(sys.argv[1]) / "source"
for row in (Path(__file__).parent/"source.sha256").read_text().splitlines():
    digest, name = row.split()
    target = root/name
    if not target.exists():
        target.parent.mkdir(parents=True,exist_ok=True)
        subprocess.run(["curl","--retry","3","-fsSL","-o",target,
                        f"https://raw.githubusercontent.com/tinnel123666888/OmniJev/{revision}/{name}"],check=True)
    if hashlib.sha256(target.read_bytes()).hexdigest()!=digest:
        raise ValueError(name)
infer = root/"mso/infer.py"
text = infer.read_text().replace('acc = "cuda" if torch.cuda.is_available() else "cpu"', 'acc = "mps"')
(root/"mso/mac.py").write_text(text)
