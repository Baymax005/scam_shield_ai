"""Optional online reputation check: Google Safe Browsing.
Set a free API key in the environment before starting the server:
    PowerShell:  $env:GOOGLE_SAFE_BROWSING_KEY = "your-key"
Without a key (or without internet) this simply returns False."""
import json
import os
import urllib.request

_URL = "https://safebrowsing.googleapis.com/v4/threatMatches:find?key={key}"


def safe_browsing(url: str) -> bool:
    key = os.environ.get("GOOGLE_SAFE_BROWSING_KEY")
    if not key:
        return False
    body = {
        "client": {"clientId": "scamshield-ai", "clientVersion": "1.0"},
        "threatInfo": {
            "threatTypes": ["MALWARE", "SOCIAL_ENGINEERING",
                            "UNWANTED_SOFTWARE", "POTENTIALLY_HARMFUL_APPLICATION"],
            "platformTypes": ["ANY_PLATFORM"],
            "threatEntryTypes": ["URL"],
            "threatEntries": [{"url": url}],
        },
    }
    try:
        req = urllib.request.Request(
            _URL.format(key=key),
            data=json.dumps(body).encode(),
            headers={"Content-Type": "application/json"},
        )
        with urllib.request.urlopen(req, timeout=3) as r:
            return bool(json.loads(r.read()).get("matches"))
    except Exception:
        return False
