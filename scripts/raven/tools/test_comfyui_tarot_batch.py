"""The tarot batch against a stand-in for ComfyUI: nothing here needs a GPU."""
import importlib.util
import json
import tempfile
import threading
import unittest
from http.server import BaseHTTPRequestHandler, HTTPServer
from pathlib import Path

try:
    import PIL  # noqa: F401
except ImportError:
    raise unittest.SkipTest("Pillow is not installed")

COMFY = Path(__file__).resolve().parents[1] / "comfyui"
SPEC = importlib.util.spec_from_file_location("run_tarot_batch", COMFY / "run_tarot_batch.py")
batch = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(batch)
MANIFEST = json.loads(batch.MANIFEST.read_text(encoding="utf-8"))
TEMPLATE = json.loads(batch.WORKFLOW.read_text(encoding="utf-8"))


def registry():
    """The inputs of each node as the graph uses them, with `images` as a growing one."""
    info = {}
    for node in TEMPLATE.values():
        names = {key.split(".")[0]: ["ANY"] for key in node["inputs"]}
        info[node["class_type"]] = {"input": {"required": names}, "output": ["ANY", "ANY"]}
    return info


class TarotBatch(unittest.TestCase):
    def test_every_card_once(self):
        batch.check(MANIFEST, TEMPLATE)
        self.assertEqual(78, len(MANIFEST["jobs"]))

    def test_old_nude_figures_never_reach_the_model(self):
        for job in MANIFEST["jobs"]:
            graph = batch.build(TEMPLATE, MANIFEST, job)
            self.assertEqual(job["fromOldCard"], "images.image_2" in graph["20"]["inputs"])
            self.assertIn("fully dressed", graph["20"]["inputs"]["prompt"])
            self.assertIn("nudity", graph["20"]["inputs"]["negative_prompt"])
        drawn_anew = {job["id"] for job in MANIFEST["jobs"] if not job["fromOldCard"]}
        self.assertLessEqual({"m06", "m15", "m17", "m19", "m20", "m21"}, drawn_anew)

    def test_canvas(self):
        for card in ("m09", "m17"):
            job = next(job for job in MANIFEST["jobs"] if job["id"] == card)
            self.assertEqual((864, 1504), batch.canvas(MANIFEST, job).size)

    def test_graph_check(self):
        graph = batch.build(TEMPLATE, MANIFEST, MANIFEST["jobs"][0])
        self.assertEqual([], batch.problems_with(graph, registry()))
        broken = registry()
        del broken["QwenImage21Cache"]
        self.assertTrue(batch.problems_with(graph, broken))

    def test_run_and_collect(self):
        sent = []

        class Comfy(BaseHTTPRequestHandler):
            def reply(self, data):
                body = json.dumps(data).encode()
                self.send_response(200)
                self.end_headers()
                self.wfile.write(body)

            def do_GET(self):
                if self.path == "/object_info":
                    self.reply(registry())
                elif self.path.startswith("/history/"):
                    name = self.path.rsplit("/", 1)[1]
                    self.reply({name: {"outputs": {"30": {"images": [{"filename": name + "_00001_.png"}]}}}})
                else:
                    self.reply({"system": {"comfyui_version": "test"}})

            def do_POST(self):
                graph = json.loads(self.rfile.read(int(self.headers["Content-Length"])))["prompt"]
                sent.append(graph)
                card = graph["30"]["inputs"]["filename_prefix"].rsplit("/", 1)[1]
                (output / f"{card}_00001_.png").write_bytes(b"first")
                (output / f"{card}_00002_.png").write_bytes(b"second")
                self.reply({"prompt_id": card})

            def log_message(self, *_args):
                pass

        with tempfile.TemporaryDirectory() as temp:
            root = Path(temp)
            output = root / "output" / batch.OUTPUT
            output.mkdir(parents=True)
            server = HTTPServer(("127.0.0.1", 0), Comfy)
            threading.Thread(target=server.serve_forever, daemon=True).start()
            try:
                address = f"http://127.0.0.1:{server.server_port}"
                self.assertEqual(0, batch.main(["--server", address, "--comfy-root", temp, "--trial", "--take", "1"]))
            finally:
                server.shutdown()
                server.server_close()
            self.assertEqual(set(MANIFEST["trial"]), {graph["30"]["inputs"]["filename_prefix"][-3:] for graph in sent})
            for graph in sent:
                self.assertTrue((root / "input" / graph["11"]["inputs"]["image"]).is_file())
            self.assertEqual(0, batch.main(["--comfy-root", temp, "--collect", str(root / "deck")]))
            self.assertEqual(b"second", (root / "deck/m09.png").read_bytes())


if __name__ == "__main__":
    unittest.main()
