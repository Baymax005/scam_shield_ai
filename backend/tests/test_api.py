from fastapi.testclient import TestClient

from app.main import app

client = TestClient(app)


def post(text, kind="text"):
    r = client.post("/analyze", json={"type": kind, "content": text})
    assert r.status_code == 200
    return r.json()


def test_health():
    r = client.get("/health")
    assert r.status_code == 200 and r.json()["status"] == "ok"


def test_wallet_scam_is_scam():
    assert post("JazzCash Alert: Your account will be blocked within 2 hours. "
                "Reply with your 4-digit MPIN and CNIC number.")["verdict"] == "scam"


def test_legit_bank_alert_not_scam():
    body = post("HBL: Rs. 2,500.00 debited from A/C *4821 via POS at Al-Fatah Lahore. "
                "For queries call 021-111-111-425.")
    assert body["verdict"] != "scam"


def test_legit_otp_warning_safe():
    body = post("Your OTP is 482913. Do not share it with anyone.")
    assert body["verdict"] == "safe"
    assert body["score"] <= 33


def test_new_phishing_without_old_keywords_is_flagged():
    body = post("Unusual sign-in detected on your account. Confirm your identity at "
                "http://secure-hbl-login.xyz/verify")
    assert body["score"] >= 34


def test_lookalike_link_flagged():
    assert post("http://jazzcsh-verify.top/login", "link")["score"] >= 34


def test_real_brand_link_safe():
    assert post("https://www.jazzcash.com.pk/", "link")["verdict"] == "safe"


def test_legit_gov_uk_safe():
    body = post("https://www.gov.uk", "link")
    assert body["verdict"] == "safe"
    assert body["score"] <= 33


def test_homograph_link_flagged():
    body = post("http://gоogle.com", "link")
    assert body["score"] >= 34
    assert "Link uses look-alike non-standard characters (homograph)" in body["flags"]


def test_fake_gov_lure_flagged():
    body = post("https://gov-uk-payment-fine-verify.com", "link")
    assert body["score"] >= 34
    assert "Imitates a government service with a payment or verification lure" in body["flags"]


def test_email_spoof_flagged():
    mail = ("From: Support <help@paypal.com>\nReply-To: <claims@mail-pay.xyz>\n"
            "Authentication-Results: spf=fail\nSubject: Account notice\n\n"
            "Please verify your account details at http://paypal-secure.top/login")
    assert post(mail, "email")["verdict"] in ("suspicious", "scam")


def test_models_metrics_endpoint():
    r = client.get("/models/metrics")
    assert r.status_code == 200
    data = r.json()
    assert "models" in data
    assert "metrics" in data


def test_analyze_includes_ml_used():
    body = post("Hello, meeting at 3 PM.")
    assert isinstance(body["ml_used"], bool)


def test_validation():
    assert client.post("/analyze", json={"content": ""}).status_code == 422
    assert client.post("/analyze", json={"content": "a" * 5001}).status_code == 422
    assert client.post("/analyze", json={"type": "image", "content": "x"}).status_code == 422


def test_feedback_validation():
    assert client.post("/feedback", json={"content": "x", "correct_label": "maybe"}).status_code == 422
