import json
import os
from urllib import request
from prepare import ROOT

PROMPT = (ROOT / "prompts/analyst.txt").read_text(encoding="utf8")
NOTES = {
    "reset": "The recorded password reset makes stale credentials plausible. Repeated failures also fit possible brute force (T1110). Confirm the reset with the account owner and check subsequent sign-ins.",
    "failures": "Repeated failures warrant review for possible brute force (T1110). A mistyped or cached password could produce similar events. Check the account's sign-in history before escalating.",
    "network": "The connection received one or more detector flags. Unusual legitimate traffic can also trigger them. Review surrounding flows and the service baseline. Evidence is insufficient for a specific ATT&CK technique."
}

def offline(alert):
    return alert["evidence"] + "\n\n" + NOTES[alert["context"]]

def live(alert):
    model = os.environ.get("OLLAMA_MODEL", "qwen2.5:1.5b")
    payload = dict(model=model, system=PROMPT, prompt=json.dumps(alert), stream=False, options={"temperature":0, "seed":42})
    req = request.Request("http://127.0.0.1:11434/api/generate",data=json.dumps(payload).encode(),headers={"Content-Type":"application/json"})
    with request.urlopen(req,timeout=90) as response:
        answer = json.load(response)["response"].strip()
    if not answer:
        raise ValueError("Empty model response")
    return answer
