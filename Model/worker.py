"""One offline, shared OmniJev model. No paths, commands or URLs from the input."""
import base64
import io
import json
import os
from pathlib import Path
import sys

os.environ.update(HF_HUB_OFFLINE="1", HF_HUB_DISABLE_TELEMETRY="1",
                  TOKENIZERS_PARALLELISM="false", TORCH_FORCE_WEIGHTS_ONLY_LOAD="1",
                  MSO_FLA="0", MSO_STATE_CACHE="1", PYTORCH_ENABLE_MPS_FALLBACK="0")
root = Path.cwd()
sys.path.insert(0, str(root / "source"))
import torch
from mso.mac import MSO1
from mso import records

torch.set_num_threads(2)
if not torch.backends.mps.is_available():
    raise RuntimeError("MPS unavailable")
model = MSO1(str(root / "adapter"), str(root / "base"), max_pixels=230400)
read_image = records.video_content

def choose(req):
    # The upstream image loader accepts a file-like object. Keep game pixels in RAM.
    image = base64.b64decode(req["image"], validate=True)
    records.video_content = lambda path, video, text: read_image(io.BytesIO(image), None, text)
    labels = req["labels"]
    question = {"type":"choice", "instructions":req["instruction"],
                "criteria":{label:None for label in labels}}
    try:
        with torch.inference_mode():
            result = model.system_one({"images":["memory"]}, {"target":question})["target"]
        return {k:result[k] for k in ("choice", "valid", "confidence", "abstain")}
    finally:
        records.video_content = read_image
        model._cache.clear()
        model._vc = model._vc_key = None

for line in sys.stdin.buffer:
    try:
        request = json.loads(line)
        answer = choose(request)
        print(json.dumps(answer,ensure_ascii=False,allow_nan=False),flush=True)
    except Exception:
        print("{}",flush=True)
    finally:
        request = line = None
