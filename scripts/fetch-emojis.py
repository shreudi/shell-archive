#!/usr/bin/env python3
import urllib.request
import json
import os

URL = "https://raw.githubusercontent.com/milesj/emojibase/master/packages/data/en/compact.raw.json"
ASSETS_DIR = os.path.join(os.path.dirname(__file__), "..", "assets")
OUTPUT = os.path.join(ASSETS_DIR, "emojis.js")

print(f"Fetching emojis from {URL}...")
req = urllib.request.Request(URL, headers={'User-Agent': 'Mozilla/5.0'})

try:
    with urllib.request.urlopen(req) as response:
        data = json.loads(response.read().decode())
except Exception as e:
    print(f"Failed to fetch emojis: {e}")
    exit(1)

result = []
for item in data:
    if 'unicode' in item and 'label' in item:
        result.append({
            "u": item['unicode'],
            "n": item['label'],
            "t": item.get('tags', [])
        })

os.makedirs(ASSETS_DIR, exist_ok=True)
with open(OUTPUT, 'w', encoding='utf-8') as f:
    f.write(".pragma library\n")
    f.write("var data = ")
    json.dump(result, f, separators=(',', ':'), ensure_ascii=False)
    f.write(";\n")

print(f"Successfully saved {len(result)} emojis to {OUTPUT}")
