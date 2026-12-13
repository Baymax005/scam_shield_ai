"""Hybrid analyzer: rules + trained text model + URL checks + email header checks.
The final score is the HIGHEST of the signals, because a missed scam costs more
than a false alarm. analyze() keeps the same signature as before."""
import re
from dataclasses import dataclass
from typing import List, Tuple

from ..ml_features import extract_urls, is_trusted, url_signals
from ..schemas import AnalyzeResponse
from . import ml_model, reputation


@dataclass(frozen=True)
class Rule:
    pattern: re.Pattern
    flag: str
    weight: int
    reason: str
    tip: str


def _r(p: str) -> re.Pattern:
    return re.compile(p, re.IGNORECASE | re.DOTALL)


_PROTECTIVE_OTP_RE = _r(
    r"\b(do not|don't|never)\s+share\b.{0,35}\b(otp|pin|mpin|code|password|passcode)\b"
    r"|\b(otp|pin|mpin|code|password|passcode)\b.{0,35}\b(do not|don't|never)\s+share\b"
)

_SENSITIVE_FLAG = "Asks for sensitive personal or account details"

RULES = [
    Rule(
        _r(
            r"\b(share|send|reply|enter|provide|give|tell|submit|confirm|verify|type|forward|read out)\b"
            r".{0,45}\b(pin|mpin|otp|password|cvv|cnic|verification code|passcode)\b"
            r"|\b(pin|mpin|otp|password|cvv|cnic)\b"
            r".{0,30}\b(required|needed|to verify|to unlock|to restore|to claim|with (our|the) agent|below|here)\b"
        ),
        _SENSITIVE_FLAG,
        45,
        "Banks and wallets never ask for your PIN, OTP, password or CNIC in a message.",
        "Never share a PIN or OTP with anyone. Call the official helpline instead.",
    ),
    Rule(_r(r"\b(immediately|urgent(ly)?|within \d+ (hours?|minutes?)|blocked|suspended|last warning|expires?)\b"),
         "Creates false urgency", 25,
         "Scammers add deadlines and threats to make you act before you think.",
         "Pause. Real organizations give you time and official ways to verify."),
    Rule(_r(r"\b(congratulations|winner|won|prize|reward|lottery|claim)\b"),
         "Promises a prize or reward", 25,
         "Unexpected prizes and rewards are a classic bait. You cannot win a draw you did not enter.",
         "If you did not enter it, you did not win it."),
    Rule(_r(r"\b(send|transfer|pay|deposit)\b.{0,30}\b(fee|charges?|rs\.?|pkr|\$)"),
         "Asks you to send money", 30,
         "Legitimate programs do not ask you to pay a fee to receive money.",
         "Never pay a fee to unlock a prize, parcel or payment."),
    Rule(_r(r"\b(registration fee|training fee|security deposit|processing fee|release fee|customs fee|redelivery fee|tax charge)\b"),
         "Asks for an upfront fee or charge", 30,
         "Scammers frequently demand a small registration, processing or release fee before sending money or parcels.",
         "Never pay an upfront fee for a job, prize, parcel or relief payment."),
    Rule(_r(r"\b(call|whatsapp|contact)\b.{0,30}\b(03\d{2}[-\s]?\d{7}|\+92\s?3\d{2}|this number|private number|our agent)\b.{0,35}\b(claim|prize|approved|relief|bisp|ehsaas|reward|unlock|restore|job)\b"),
         "Asks you to contact a private number to claim or unlock funds", 25,
         "Official organizations do not ask you to call or WhatsApp a private mobile number to claim funds.",
         "Verify only through the official organization helpline or website."),
    Rule(_r(r"\b(verify|confirm|update|validate)\b.{0,40}\b(account|details|information|identity|billing|payment)\b"),
         "Asks you to verify or update your account", 25,
         "Phishing messages often ask you to 'verify' or 'update' account details through a link.",
         "Open the official app or website yourself instead of using the link."),
    Rule(_r(r"\b(dear (customer|user|client)|valued customer)\b"),
         "Generic greeting instead of your name", 10,
         "Messages from your real bank or provider usually address you by name.",
         "Be careful with messages that do not use your name."),
]

LINK_TIP = "Do not enter passwords or personal details on sites you cannot verify. Type the official address yourself."
DEFAULT_TIP = "Still verify anything unexpected using the organization's official app or number."


def verdict_from_score(score: int) -> str:
    if score <= 33:
        return "safe"
    if score <= 66:
        return "suspicious"
    return "scam"


def _domain(addr_line: str) -> str:
    m = re.search(r"@([\w.-]+)", addr_line)
    return m.group(1).lower() if m else ""


def email_checks(content: str) -> List[Tuple[str, int, str, str]]:
    """(flag, weight, reason, tip) from email headers, if present in the pasted text."""
    out = []
    frm = re.search(r"^from:.*$", content, re.I | re.M)
    rep = re.search(r"^reply-to:.*$", content, re.I | re.M)
    if frm and rep:
        a, b = _domain(frm.group(0)), _domain(rep.group(0))
        if a and b and a != b:
            out.append(("Reply address differs from the sender", 30,
                        "Replies would go to a different domain than the one that sent the email.",
                        "Do not reply. Contact the company using its official website."))
    if re.search(r"\b(spf|dkim|dmarc)\s*=\s*(fail|softfail)\b", content, re.I):
        out.append(("Sender failed email authentication checks", 40,
                    "The email did not pass sender verification, so it may be forged.",
                    "Treat the email as fake and do not open attachments or links."))
    return out


def analyze(content: str, kind: str = "text") -> AnalyzeResponse:
    # ---- 1. rules (+ email header checks) ----
    is_protective_otp = bool(_PROTECTIVE_OTP_RE.search(content))
    signals: List[Tuple[str, int, str, str]] = [
        (r.flag, r.weight, r.reason, r.tip) for r in RULES if r.pattern.search(content)
    ]
    if kind == "email" or re.search(r"^(from|subject):", content, re.I | re.M):
        signals += email_checks(content)
    rule_score = min(100, sum(w for _, w, _, _ in signals))
    if (
        not is_protective_otp
        and re.search(r"\b(mpin|cvv|cnic)\b", content, re.I)
        and rule_score > 0
        and not any(s[0] == _SENSITIVE_FLAG for s in signals)
    ):
        signals.append((
            "Mentions sensitive credentials in a risky context",
            25,
            "Sensitive details like MPIN, CVV or CNIC appear alongside suspicious wording.",
            "Never share a PIN, CVV or CNIC with anyone. Call the official helpline instead.",
        ))
        rule_score = min(100, rule_score + 25)

    # ---- 2. links: weighted signals, reputation lookup, trained URL model ----
    if kind == "link":
        urls = [content.strip()] if content.strip() else []
    else:
        urls = extract_urls(content)
    url_weight_sum = 0
    url_model_score = 0
    ml_used = False
    reputation_hit = False
    untrusted_link = False
    seen = set()
    for u in urls[:5]:
        if not is_trusted(u):
            untrusted_link = True
        for fl, weight, reason in url_signals(u):
            if fl not in seen:
                seen.add(fl)
                url_weight_sum += weight
                signals.append((fl, weight, reason, LINK_TIP))
        if reputation.safe_browsing(u):
            reputation_hit = True
            signals.append(("Listed as dangerous by Google Safe Browsing", 100,
                            "Google's Safe Browsing service lists this link as dangerous (phishing or malware).",
                            "Do not open this link."))
        p = ml_model.url_proba(u)
        if p is not None:
            ml_used = True
            url_model_score = max(url_model_score, int(round(p * 100)))
    if url_model_score >= 60:
        signals.append((
            "AI link classifier flagged this URL as likely phishing",
            url_model_score // 2,
            "The trained URL model detected structural patterns common in phishing links.",
            LINK_TIP,
        ))
    url_score = max(url_model_score, min(95, url_weight_sum))
    if reputation_hit:
        url_score = 100

    # ---- 3. trained text model ----
    ml_score = 0
    if kind != "link":
        p = ml_model.text_proba(content)
        if p is not None:
            ml_used = True
            ml_score = int(round(p * 100))
            if is_protective_otp and not urls and rule_score == 0:
                ml_score = min(ml_score, 25)
            if 40 <= ml_score < 60:
                signals.append(("Wording is partly similar to scam messages", ml_score // 3,
                                "Some of the wording resembles scam and phishing messages the AI model learned from.",
                                DEFAULT_TIP))
            if ml_score >= 60:
                signals.append(("Wording matches known scam and phishing messages", ml_score // 2,
                                "The wording closely matches scam and phishing messages the AI model learned from.",
                                "Do not act on this message. Verify through official channels."))

    final = min(100, max(rule_score + url_weight_sum, ml_score, url_score))
    signals.sort(key=lambda s: s[1], reverse=True)
    ml_confidence = max(ml_score, url_model_score) if ml_used else None

    if signals and final > 33:
        explanation = " ".join(s[2] for s in signals[:3])
        tip = signals[0][3]
    elif signals:
        explanation = ("A few weak warning signs were found, but nothing strongly "
                       "suggests a scam. " + signals[0][2])
        tip = DEFAULT_TIP
    elif kind == "link" and urls and not untrusted_link:
        explanation = "This is a recognized official website."
        tip = "Still make sure the address is typed exactly right before entering any details."
    elif kind == "link" and urls and untrusted_link:
        explanation = ("No common phishing patterns were found in this link, though it is "
                       "not on the short list of pre-verified official websites.")
        tip = LINK_TIP
    else:
        explanation = ("No common scam patterns were found. The message does not "
                       "ask for personal details, money or urgent action.")
        tip = DEFAULT_TIP

    return AnalyzeResponse(
        verdict=verdict_from_score(final),
        score=final,
        flags=[s[0] for s in signals[:6]],
        explanation=explanation,
        tip=tip,
        ml_used=ml_used,
        ml_confidence=ml_confidence,
    )
