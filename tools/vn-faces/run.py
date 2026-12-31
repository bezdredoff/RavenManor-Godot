#!/usr/bin/env python3
"""Draws everything in queue.txt on a running ComfyUI and saves it to out/. Needs only Python.
python run.py [--server http://127.0.0.1:8189] [--limit N]. Finished drawings are skipped, so it can be started again."""
import argparse
import json
import time
import urllib.parse
import urllib.request
import uuid
from pathlib import Path

HERE = Path(__file__).resolve().parent
p = argparse.ArgumentParser(description=__doc__)
p.add_argument("--server", default="http://127.0.0.1:8189")
p.add_argument("--limit", type=int, default=0)
a = p.parse_args()


def call(path, data=None, kind="application/json"):
    request = urllib.request.Request(a.server + path, data=data, headers={"Content-Type": kind, "Origin": a.server})
    with urllib.request.urlopen(request, timeout=120) as answer:
        return answer.read()


def upload(file):
    edge = uuid.uuid4().hex
    fields = {"subfolder": "RavenVnFaces", "overwrite": "true"}
    body = b"".join(f'--{edge}\r\nContent-Disposition: form-data; name="{k}"\r\n\r\n{v}\r\n'.encode() for k, v in fields.items())
    body += f'--{edge}\r\nContent-Disposition: form-data; name="image"; filename="{file.name}"\r\nContent-Type: image/png\r\n\r\n'.encode()
    call("/upload/image", body + file.read_bytes() + f"\r\n--{edge}--\r\n".encode(), f"multipart/form-data; boundary={edge}")


(HERE / "out").mkdir(exist_ok=True)
names = [n for n in (HERE / "queue.txt").read_text().split() if not (HERE / "out" / f"{n}.png").exists()]
failed = []
for name in names[: a.limit or None]:
    began = time.time()
    try:
        base = name.rsplit("_s", 1)[0]
        for file in (f"{base}.png", f"{base}.mask.png"):
            upload(HERE / "input" / file)
        work = json.loads(call("/prompt", json.dumps({"prompt": json.loads((HERE / "graphs" / f"{name}.json").read_text())}).encode()))["prompt_id"]
        while True:
            time.sleep(1)
            done = json.loads(call(f"/history/{work}")).get(work)
            if done:
                break
            if time.time() - began > 900:
                raise RuntimeError("no result in 15 minutes")
        if done["status"]["status_str"] != "success":
            raise RuntimeError(json.dumps(done["status"])[-600:])
        image = done["outputs"]["31"]["images"][0]
        (HERE / "out" / f"{name}.png").write_bytes(call("/view?" + urllib.parse.urlencode(image)))
        print(f"OK {name} {time.time() - began:.0f}s", flush=True)
    except Exception as error:
        detail = error.read().decode()[-600:] if hasattr(error, "read") else ""
        print(f"FAILED {name}: {error} {detail}", flush=True)
        failed.append(name)
        if len(failed) >= 3:
            raise SystemExit("Three failures, stopped")
print("DONE", "failed: " + ", ".join(failed) if failed else "all")
