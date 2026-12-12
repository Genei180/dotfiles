from fastapi import FastAPI
import requests
from pathlib import Path

app = FastAPI()

OLLAMA = "http://ollama:11434/api/generate"

PERSONALITY_FILE = Path("EVO.md")

def load_personality() -> str:
    if not PERSONALITY_FILE.exists():
        raise RuntimeError("personality.md not found")
    return PERSONALITY_FILE.read_text(encoding="utf-8").strip()


PERSONALITY = load_personality()

@app.post("/query")
def query(prompt: str):
    payload = {
        "model": "llama3.2:3b",
        "prompt": f"{PERSONALITY}\n\nUser:\n{prompt}",
        "stream": False
    }

    r = requests.post(OLLAMA, json=payload, timeout=300)
    #r.raise_for_status()
    return r.json()
