"""构建时下载固定版本。运行期不调用下载工具。"""
from pathlib import Path
from concurrent.futures import ThreadPoolExecutor
import hashlib
import subprocess
import sys

base = ("Qwen/Qwen3.5-0.8B", "2fc06364715b967f1860aea9cf38778875588b17")
adapter = ("tinnel123/OmniJev-0.8B", "3c9aa908f3c9d3f3ccf16bb281ee705d9e98252f")
hashes = {
    "model.safetensors-00001-of-00001.safetensors":"04b1c301231dd422b8860db31311ab2721511346a32cb1e079c4c4e5f1fe4696",
    "adapter_model.safetensors":"fecb22639ad3df3a0db3f17f096ae180a56120ef895f4ad18b4422e51727ad71",
    "head.pt":"d20f53b0c9458e01870e45154ae34ec2e313f79dd32f4980e5ccecd30354cfd7",
    "new_tok_emb.pt":"509edb2d8a1685da0ab796d7d16dce279232071c75f0ac4f4434d23f73617446",
    "ord.pt":"714697558f991f5e6cb4aacbc516d743626b17d029cd73bf386f9caa5859ba6c",
}

def fetch(file):
    target, name = file.split('/')
    repo, revision = base if target == 'base' else adapter
    dest = Path(sys.argv[1]) / file
    dest.parent.mkdir(parents=True,exist_ok=True)
    def valid(path):
        if not path.is_file(): return False
        with path.open("rb") as f:
            return name not in hashes or hashlib.file_digest(f,"sha256").hexdigest() == hashes[name]
    if valid(dest): return
    temp = dest.with_name(name+'.part')
    subprocess.run(["curl","--max-time","1200","-fLsS","--retry","3","-o",temp,
                    f"https://huggingface.co/{repo}/resolve/{revision}/{name}"],check=True)
    if not valid(temp): raise ValueError(file)
    temp.replace(dest)
    print(file,dest.stat().st_size,flush=True)

files = ['base/'+n for n in 'model.safetensors-00001-of-00001.safetensors config.json preprocessor_config.json model.safetensors.index.json tokenizer_config.json tokenizer.json chat_template.jinja video_preprocessor_config.json LICENSE'.split()]
files += ['adapter/'+n for n in 'adapter_model.safetensors head.pt ord.pt new_tok_emb.pt adapter_config.json head_meta.json processor_config.json tokenizer.json tokenizer_config.json chat_template.jinja LICENSE'.split()]
with ThreadPoolExecutor(max_workers=4) as pool:
    list(pool.map(fetch,files))
