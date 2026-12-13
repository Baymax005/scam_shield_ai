"""Shared feature code used by BOTH training scripts and the live API,
so the model sees identical inputs in training and in production."""
import math
import re
from difflib import SequenceMatcher
from typing import Dict, List, Tuple
from urllib.parse import urlparse

URL_RE = re.compile(r"(https?://[^\s<>\"']+|www\.[^\s<>\"']+)", re.IGNORECASE)

SUSPICIOUS_TLDS = {
    "xyz", "top", "click", "buzz", "icu", "club", "online", "site", "shop",
    "live", "work", "support", "link", "info", "tk", "ml", "ga", "cf", "gq",
}
SHORTENERS = {"bit.ly", "tinyurl.com", "t.co", "cutt.ly", "is.gd", "goo.gl", "rb.gy", "ow.ly"}
KEYWORDS = ["login", "verify", "update", "secure", "account", "confirm",
            "bank", "wallet", "claim", "reward", "track", "parcel", "signin", "password"]
# Brands scammers imitate. Add more local brands here.
BRANDS = [
    "jazzcash", "easypaisa", "hbl", "ubl", "meezan", "paypal", "google",
    "facebook", "whatsapp", "pakistanpost", "daraz", "nadra", "bisp",
    "ehsaas", "netflix", "amazon", "apple", "microsoft", "instagram",
    "telenet", "sadapay", "nayapay", "alfalah", "mcb", "askari", "faysal",
    "tcs", "leopards", "telenor", "jazz", "zong", "ufone", "ptcl", "fbr",
]
SECOND_LEVEL = {
    "com.pk", "org.pk", "gov.pk", "net.pk", "edu.pk",
    "co.uk", "gov.uk", "ac.uk", "org.uk",
    "com.au", "gov.au", "edu.au",
}
_GOV_KEYWORDS = ("gov", "nadra", "bisp", "ehsaas", "fbr", "hmrc", "irs", "tax")
_LURE_KEYWORDS = (
    "pay", "fine", "verify", "claim", "refund", "relief",
    "fee", "tax", "grant", "update", "login",
)


def normalize(text: str) -> str:
    """Make text easier to generalize: links and numbers become tokens."""
    t = text.replace("[.]", ".").replace("(.)", ".")
    t = URL_RE.sub(" urltoken ", t)
    t = re.sub(r"\d+", " numtoken ", t)
    return re.sub(r"\s+", " ", t).strip().lower()


def extract_urls(text: str) -> List[str]:
    t = text.replace("[.]", ".").replace("(.)", ".")
    urls = [u.rstrip(".,);]'\"") for u in URL_RE.findall(t)]
    seen, out = set(), []
    for u in urls:
        if u not in seen:
            seen.add(u)
            out.append(u)
    return out


def _entropy(s: str) -> float:
    if not s:
        return 0.0
    probs = [s.count(c) / len(s) for c in set(s)]
    return -sum(p * math.log2(p) for p in probs)


def _parse(url: str):
    u = url.strip()
    p = urlparse(u if "://" in u else "http://" + u)
    host = (p.hostname or "").lower()
    return u, p, host


def _main_label(host: str) -> str:
    parts = host.split(".")
    if len(parts) >= 3 and ".".join(parts[-2:]) in SECOND_LEVEL:
        return parts[-3]
    return parts[-2] if len(parts) >= 2 else host


def has_non_ascii(host: str) -> bool:
    return any(ord(c) > 127 for c in host)


def is_official_public_domain(host: str) -> bool:
    return host == "gov.uk" or host.endswith(
        (".gov.uk", ".gov.pk", ".gov", ".edu", ".edu.pk", ".ac.uk")
    )


def has_gov_lure(host: str, full_url: str, trusted: bool) -> bool:
    if trusted or is_official_public_domain(host):
        return False
    lower = full_url.lower()
    return any(g in host for g in _GOV_KEYWORDS) and any(
        lure in lower for lure in _LURE_KEYWORDS
    )


def url_features(url: str) -> Dict[str, float]:
    u, p, host = _parse(url)
    parts = host.split(".")
    tld = parts[-1] if len(parts) > 1 else ""
    main = _main_label(host)

    brand_in_host = any(b in host for b in BRANDS)
    brand_is_main = main in BRANDS
    brand_misuse = 1 if brand_in_host and not brand_is_main else 0
    lookalike = 0
    for token in [t for t in re.split(r"[-_.]", main) if len(t) >= 4]:
        for b in BRANDS:
            if token != b and SequenceMatcher(None, token, b).ratio() >= 0.8:
                lookalike = 1

    trusted = is_trusted(url)
    path_depth = len([seg for seg in (p.path or "").split("/") if seg])
    digit_ratio = round(sum(c.isdigit() for c in host) / max(1, len(host)), 4)

    return {
        "len": len(u),
        "host_len": len(host),
        "n_dots": host.count("."),
        "n_hyphens": host.count("-"),
        "n_digits_host": sum(c.isdigit() for c in host),
        "n_subdomains": max(0, len(parts) - 2),
        "has_ip": 1 if re.fullmatch(r"\d{1,3}(\.\d{1,3}){3}", host) else 0,
        "has_at": 1 if "@" in u else 0,
        "is_https": 1 if p.scheme == "https" else 0,
        "susp_tld": 1 if tld in SUSPICIOUS_TLDS else 0,
        "shortener": 1 if host in SHORTENERS else 0,
        "path_len": len(p.path or ""),
        "query_len": len(p.query or ""),
        "kw_count": sum(k in u.lower() for k in KEYWORDS),
        "host_entropy": _entropy(host),
        "punycode": 1 if "xn--" in host else 0,
        "brand_misuse": brand_misuse,
        "lookalike": lookalike,
        "has_non_ascii": 1 if has_non_ascii(host) else 0,
        "has_gov_lure": 1 if has_gov_lure(host, u, trusted) else 0,
        "path_depth": path_depth,
        "digit_ratio": digit_ratio,
    }


def url_flags(url: str) -> List[str]:
    """Human-readable reasons, used for the explanation screen."""
    f = url_features(url)
    out = []
    if f["has_non_ascii"]:
        out.append("Link uses look-alike non-standard characters (homograph)")
    if f["has_gov_lure"]:
        out.append("Imitates a government service with a payment or verification lure")
    if f["has_ip"]:
        out.append("Link uses a raw IP address instead of a website name")
    if f["brand_misuse"]:
        out.append("Link imitates a well-known brand")
    if f["lookalike"]:
        out.append("Link looks like a misspelled version of a known brand")
    if f["susp_tld"]:
        out.append("Link uses a risky domain ending")
    if f["shortener"]:
        out.append("Uses a shortened link")
    if f["has_at"]:
        out.append("Link contains an @ symbol to hide its real address")
    if f["punycode"]:
        out.append("Link uses disguised special characters")
    if f["n_subdomains"] >= 3 or f["n_hyphens"] >= 3:
        out.append("Link has an unusually complicated address")
    return out


# Sites we positively recognise as official. ONLY these can be called "Safe"
# on link alone. Edit/extend this list (check each domain yourself).
TRUSTED_DOMAINS = {
    "google.com", "youtube.com", "facebook.com", "instagram.com", "whatsapp.com",
    "wikipedia.org", "github.com", "microsoft.com", "apple.com", "amazon.com",
    "paypal.com", "netflix.com", "linkedin.com", "x.com", "bbc.com",
    "stackoverflow.com", "flutter.dev", "gov.uk", "openai.com", "coursera.org",
    "udemy.com", "reddit.com", "zoom.us", "dropbox.com", "spotify.com", "tiktok.com",
    "jazzcash.com.pk", "easypaisa.com.pk", "hbl.com", "ubl.com.pk",
    "meezanbank.com", "daraz.pk", "nadra.gov.pk", "pakpost.gov.pk",
    "bisp.gov.pk", "dawn.com", "sadapay.pk", "nayapay.com", "bankalfalah.com",
    "mcb.com.pk", "tcsexpress.com", "fbr.gov.pk", "hec.gov.pk",
}


def registered_domain(host: str) -> str:
    parts = host.split(".")
    if len(parts) >= 3 and ".".join(parts[-2:]) in SECOND_LEVEL:
        return ".".join(parts[-3:])
    return ".".join(parts[-2:]) if len(parts) >= 2 else host


def is_trusted(url: str) -> bool:
    _, _, host = _parse(url)
    return registered_domain(host) in TRUSTED_DOMAINS or is_official_public_domain(host)


def url_signals(url: str) -> List[Tuple[str, int, str]]:
    """(flag, weight, reason) for one link."""
    u, p, host = _parse(url)
    if not host:
        return []
    f = url_features(url)
    trusted = is_trusted(url)
    out: List[Tuple[str, int, str]] = []
    if f["has_non_ascii"]:
        out.append(("Link uses look-alike non-standard characters (homograph)", 40,
                    "The website address uses disguised non-English characters to imitate a real website."))
    if f["has_gov_lure"]:
        out.append(("Imitates a government service with a payment or verification lure", 35,
                    "Official government websites do not ask for fines or verification on unrelated domains."))
    if f["has_ip"]:
        out.append(("Link uses a raw IP address instead of a website name", 35,
                    "Real companies use proper website names, not raw IP addresses."))
    if f["brand_misuse"] and not trusted:
        out.append(("Link imitates a well-known brand", 30,
                    "The address contains a famous brand name but is not that brand's real website."))
    if f["lookalike"] and not trusted:
        out.append(("Link looks like a misspelled version of a known brand", 30,
                    "The address is a slightly altered copy of a well-known brand name."))
    if f["susp_tld"]:
        out.append(("Link uses a risky domain ending", 25,
                    "The link ends in a domain type that scammers often register cheaply."))
    if f["shortener"]:
        out.append(("Uses a shortened link", 20, "Shortened links hide where they really lead."))
    if f["has_at"]:
        out.append(("Link contains an @ symbol to hide its real address", 30,
                    "An @ in a link can disguise the real destination."))
    if f["punycode"]:
        out.append(("Link uses disguised special characters", 25,
                    "Look-alike characters can make a fake address appear genuine."))
    if f["n_subdomains"] >= 3 or f["n_hyphens"] >= 3:
        out.append(("Link has an unusually complicated address", 15,
                    "Very long, hyphen-filled addresses are common in phishing links."))
    if "://" in u and p.scheme == "http":
        out.append(("Link is not encrypted (http, not https)", 20,
                    "The link does not use HTTPS, so anything you type on that site can be seen or changed."))
    if not trusted and f["kw_count"] >= 1:
        out.append(("Link asks for login, verification or similar on an unrecognized site", 20,
                    "Words like login or verify on an unfamiliar site are typical of phishing pages."))
    return out
