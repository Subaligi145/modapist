"""Firebase emülatörü (demo-gardirop) için küçük REST yardımcıları.

ornek_veri.py ve kural_testi.py tarafından kullanılır.
"owner" token'ı güvenlik kurallarını atlar (yalnızca emülatörde geçerli).
"""
import json
import urllib.error
import urllib.parse
import urllib.request
from datetime import datetime, timedelta, timezone

PROJE = "demo-gardirop"
AUTH = "http://127.0.0.1:9098"
FS = "http://127.0.0.1:8189"
STORAGE = "http://127.0.0.1:9199"
KOVA = f"{PROJE}.appspot.com"
KOK = f"projects/{PROJE}/databases/(default)/documents"
SAHIP = "owner"


def istek(yontem, url, govde=None, token=None):
    veri = json.dumps(govde).encode() if govde is not None else None
    r = urllib.request.Request(url, data=veri, method=yontem)
    r.add_header("Content-Type", "application/json")
    if token:
        r.add_header("Authorization", f"Bearer {token}")
    try:
        with urllib.request.urlopen(r) as y:
            return y.status, json.loads(y.read() or b"{}")
    except urllib.error.HTTPError as h:
        return h.code, json.loads(h.read() or b"{}")


class Zaman:
    """Firestore timestamp değeri; gün farkıyla oluşturulur."""

    def __init__(self, gun=0, saat=12):
        bugun = datetime.now(timezone.utc).replace(hour=saat, minute=0, second=0,
                                                   microsecond=0)
        self.t = bugun + timedelta(days=gun)


def deger(v):
    if v is None:
        return {"nullValue": None}
    if isinstance(v, Zaman):
        return {"timestampValue": v.t.strftime("%Y-%m-%dT%H:%M:%SZ")}
    if isinstance(v, bool):
        return {"booleanValue": v}
    if isinstance(v, int):
        return {"integerValue": str(v)}
    if isinstance(v, float):
        return {"doubleValue": v}
    if isinstance(v, str):
        return {"stringValue": v}
    if isinstance(v, dict):
        return {"mapValue": {"fields": alanlar(v)}}
    if isinstance(v, list):
        return {"arrayValue": {"values": [deger(x) for x in v]}}
    raise TypeError(v)


def alanlar(d):
    return {k: deger(v) for k, v in d.items()}


def alan_yolu(*parcalar):
    """Rakamla başlayan anahtarlar (beden "38") ters tırnak ister."""
    return ".".join(p if p.isidentifier() else f"`{p}`" for p in parcalar)


def yaz_belge(yol, veri, sunucu_zamani=()):
    w = {"update": {"name": f"{KOK}/{yol}", "fields": alanlar(veri)}}
    if sunucu_zamani:
        w["updateTransforms"] = [{"fieldPath": a, "setToServerValue": "REQUEST_TIME"}
                                 for a in sunucu_zamani]
    return w


def guncelle(yol, veri=None, artir=None, sunucu_zamani=()):
    """veri: yazılacak alanlar ("a.b" noktalı yol olabilir);
    artir: {alan_yolu: miktar}; sunucu_zamani: sunucu saati yazılacak yollar."""
    veri = veri or {}
    ic = {}
    for k, v in veri.items():
        hedef, *ust = ic, *k.split(".")[:-1]
        for parca in ust:
            hedef = hedef.setdefault(parca, {})
        hedef[k.split(".")[-1]] = v
    w = {"update": {"name": f"{KOK}/{yol}", "fields": alanlar(ic)},
         "updateMask": {"fieldPaths": [".".join(alan_yolu(p) for p in k.split("."))
                                       for k in veri]},
         "currentDocument": {"exists": True}}
    donusum = [{"fieldPath": a, "increment": deger(n)} for a, n in (artir or {}).items()]
    donusum += [{"fieldPath": a, "setToServerValue": "REQUEST_TIME"} for a in sunucu_zamani]
    if donusum:
        w["updateTransforms"] = donusum
    return w


def sil(yol):
    return {"delete": f"{KOK}/{yol}"}


def commit(token, yazimlar):
    s, y = istek("POST", f"{FS}/v1/{KOK.rsplit('/documents', 1)[0]}/documents:commit",
                 {"writes": yazimlar}, token)
    return s


def oku(token, yol):
    return istek("GET", f"{FS}/v1/{KOK}/{yol}", token=token)


def sorgu(token, koleksiyon, alan=None, op=None, v=None):
    q = {"from": [{"collectionId": koleksiyon}]}
    if alan:
        q["where"] = {"fieldFilter": {"field": {"fieldPath": alan}, "op": op,
                                      "value": deger(v)}}
    s, _ = istek("POST", f"{FS}/v1/{KOK}:runQuery", {"structuredQuery": q}, token)
    return s


def _depola(yontem, token, yol, govde=None, tur=None, ek=""):
    ad = urllib.parse.quote(yol, safe="")
    if yontem == "POST":
        url = f"{STORAGE}/v0/b/{KOVA}/o?name={ad}"
    else:
        url = f"{STORAGE}/v0/b/{KOVA}/o/{ad}{ek}"
    r = urllib.request.Request(url, data=govde, method=yontem)
    if tur:
        r.add_header("Content-Type", tur)
    if token:
        r.add_header("Authorization", f"Firebase {token}")
    try:
        with urllib.request.urlopen(r) as y:
            return y.status
    except urllib.error.HTTPError as h:
        return h.code


def _depola_sifirla():
    urllib.request.urlopen(urllib.request.Request(f"{STORAGE}/internal/reset",
                                                  data=b"", method="POST")).close()


def depola_yukle(token, yol, tur="video/mp4", icerik=b"video"):
    return _depola("POST", token, yol, icerik, tur)


def depola_oku(token, yol):
    return _depola("GET", token, yol, ek="?alt=media")


def depola_sil(token, yol):
    return _depola("DELETE", token, yol)


def sifirla():
    istek("DELETE", f"{FS}/emulator/v1/projects/{PROJE}/databases/(default)/documents")
    istek("DELETE", f"{AUTH}/emulator/v1/projects/{PROJE}/accounts")
    _depola_sifirla()


def kullanici(eposta, sifre="gardirop123"):
    _, y = istek("POST", f"{AUTH}/identitytoolkit.googleapis.com/v1/accounts:signUp?key=x",
                 {"email": eposta, "password": sifre, "returnSecureToken": True})
    return y["localId"], y["idToken"]
