"""Emülatörü örnek veriyle doldurur (elle deneme için). Önceki veriyi SİLER.

Önce emülatörü başlat:
  ~/firebase-cli/firebase.exe emulators:start --only auth,firestore,storage --project demo-gardirop
Sonra: python tool/ornek_veri.py

Test hesapları (yalnızca yerel emülatör, şifre hepsinde: gardirop123):
  depo@gardirop.test  -> Depo Ekibi (yönetici; Profil > Yönetim paneli)
  elif@gardirop.test  -> Elif, Gece üyesi; biri gecikmiş 3 kiralama
  can@gardirop.test   -> Can, üyeliksiz; kargoda / iade yolunda kiralamalar
"""
import json
import pathlib
import sys

from emulator import (SAHIP, Zaman, commit, depola_yukle, kullanici, sifirla,
                      yaz_belge)

KATALOG = pathlib.Path(__file__).with_name("demo_katalog.json")
VIDEO = pathlib.Path(__file__).with_name("ornek_video.mp4")

# Kiralama bu duruma geldiyse o anın videosu çekilmiş olmalı:
# (an, satıcı mı, etkinliğe göre çekim günü; None = iade günü)
VIDEO_ANLARI = [
    ("gonderim", True, "kargoda", -3),
    ("teslimAlim", False, "teslimEdildi", -2),
    ("iadeGonderim", False, "iadeBekleniyor", None),
    ("iadeAlim", True, "tamamlandi", None),
]
SIRA = ["hazirlaniyor", "kargoda", "teslimEdildi", "iadeBekleniyor", "tamamlandi"]


def main():
    sifirla()
    depo, t_depo = kullanici("depo@gardirop.test")
    elif_, t_elif = kullanici("elif@gardirop.test")
    can, t_can = kullanici("can@gardirop.test")
    token = {depo: t_depo, elif_: t_elif, can: t_can}
    yuklenecek = []  # (token, storage yolu)

    yazimlar = [
        yaz_belge(f"yoneticiler/{depo}", {"ad": "Depo Ekibi"}),
        yaz_belge(f"kullanicilar/{depo}", {"ad": "Depo Ekibi", "kadinBeden": "",
                                           "erkekBeden": "", "plan": "yok",
                                           "favoriler": []}),
        yaz_belge(f"kullanicilar/{elif_}", {"ad": "Elif", "kadinBeden": "38",
                                            "erkekBeden": "", "plan": "gece",
                                            "favoriler": ["k1", "k4"]}),
        yaz_belge(f"kullanicilar/{can}", {"ad": "Can", "kadinBeden": "",
                                          "erkekBeden": "50", "plan": "yok",
                                          "favoriler": ["k6"]}),
    ]

    katalog = json.loads(KATALOG.read_text(encoding="utf-8"))
    fiyat = {k["id"]: k for k in katalog}
    stok = {}
    for i, k in enumerate(katalog):
        id_ = k.pop("id")
        yazimlar.append(yaz_belge(f"kiyafetler/{id_}", k))
        # Ortadaki bedenlerden 2, kenarlardan 1 parça.
        b = k["bedenler"]
        stok[id_] = {"toplam": {x: (2 if 0 < j < len(b) - 1 else 1)
                                for j, x in enumerate(b)},
                     "kirada": {}, "bakimda": {}}
    # Bir parça bakımda dursun.
    stok["k4"]["bakimda"]["36"] = 1
    stok["k4"]["toplam"]["36"] -= 1

    # (sahip, ad, kıyafet, beden, etkinlik günü, gün, üyelikle, güvence, durum,
    #  oluşturulma günü, hasarlı)
    kiralar = [
        (elif_, "Elif", "k1", "38", 5, 8, True, True, "hazirlaniyor", -1, False),
        (elif_, "Elif", "k2", "S", -6, 4, False, True, "teslimEdildi", -15, False),
        (elif_, "Elif", "k8", "M", -40, 4, False, False, "tamamlandi", -50, False),
        (can, "Can", "k6", "50", 2, 4, False, True, "kargoda", -4, False),
        (can, "Can", "k5", "48", -3, 4, False, False, "iadeBekleniyor", -12, False),
        (can, "Can", "k7", "46", 3, 8, False, True, "hazirlaniyor", 0, False),
        (can, "Can", "k10", "38", -30, 4, False, True, "tamamlandi", -40, True),
    ]
    for n, (uid, ad, kid, beden, etk, gun, uye, guv, durum, olus, hasar) in \
            enumerate(kiralar, 1):
        k = fiyat[kid]
        ucret = (0 if uye else (k["kira4"] if gun == 4 else k["kira8"])) + (99 if guv else 0)
        belge = {"uid": uid, "musteriAd": ad, "kiyafetId": kid, "beden": beden,
                 "tarih": Zaman(etk), "gun": gun, "ucret": ucret, "uyelikle": uye,
                 "guvence": guv, "durum": durum, "olusturma": Zaman(olus, saat=9)}
        videolar = {}
        for an, satici, gerekli, gun_farki in VIDEO_ANLARI:
            if SIRA.index(durum) < SIRA.index(gerekli):
                break
            # İade günü = teslim (etkinlikten 2 gün önce) + kiralama süresi;
            # depo iadeyi ertesi gün açar.
            if gun_farki is None:
                cekim = etk - 2 + gun + (1 if an == "iadeAlim" else 0)
            else:
                cekim = etk + gun_farki
            yol = f"kiralamalar/ornek{n}/{an}_{n}"
            cekici = depo if satici else uid
            videolar[an] = {"yol": yol, "uid": cekici, "zaman": Zaman(cekim, saat=10)}
            yuklenecek.append((token[cekici], yol))
        if videolar:
            belge["videolar"] = videolar
        if durum == "tamamlandi":
            belge["hasarli"] = hasar
        else:
            s = stok[kid]["kirada"]
            s[beden] = s.get(beden, 0) + 1
        yazimlar.append(yaz_belge(f"kiralamalar/ornek{n}", belge))

    for id_, s in stok.items():
        yazimlar.append(yaz_belge(f"stok/{id_}", s))

    durum = commit(SAHIP, yazimlar)
    if durum != 200:
        sys.exit(f"Yazılamadı (HTTP {durum}). Emülatör açık mı?")
    # Videolar, kiralama belgeleri yazıldıktan sonra gerçek hesaplarla
    # yüklenir; böylece storage.rules de devreye girer.
    icerik = VIDEO.read_bytes()
    for t, yol in yuklenecek:
        durum = depola_yukle(t, yol, icerik=icerik)
        if durum != 200:
            sys.exit(f"Video yüklenemedi: {yol} (HTTP {durum})")

    print(f"Tamam: {len(katalog)} kıyafet, {len(kiralar)} kiralama, "
          f"{len(yuklenecek)} teslim videosu, 3 hesap.")
    print("Giriş: elif@gardirop.test / depo@gardirop.test  (şifre gardirop123)")


if __name__ == "__main__":
    main()
