"""Firestore güvenlik kurallarını emülatörde dener. Emülatör verisini SİLER.

Önce: ~/firebase-cli/firebase.exe emulators:start --only auth,firestore,storage --project demo-gardirop
Sonra: python tool/kural_testi.py
"""
import sys

from emulator import (SAHIP, Zaman, alan_yolu, commit, depola_oku, depola_sil,
                      depola_yukle, guncelle, kullanici, oku, sifirla, sil, sorgu,
                      yaz_belge)

sonuclar = []


def bekle(ad, durum, izinli):
    tamam = (durum == 200) == izinli
    sonuclar.append(tamam)
    print(("GEÇTİ " if tamam else "KALDI ") + ad + f" (HTTP {durum})")


def profil(plan="yok", ad="Test"):
    return {"ad": ad, "kadinBeden": "", "erkekBeden": "", "plan": plan,
            "favoriler": []}


def kira_belgesi(uid, **degis):
    b = {"uid": uid, "musteriAd": "Elif", "kiyafetId": "k1", "beden": "38",
         "tarih": Zaman(10), "gun": 4, "ucret": 1290 + 99, "uyelikle": False,
         "guvence": True, "durum": "hazirlaniyor"}
    b.update(degis)
    return b


def kirala(token, kid, belge, stok_artis=1, stok_yaz=True, kiralama_yaz=True):
    """Uygulamanın yaptığı batch: kiralama + stok sayacı."""
    yazimlar = []
    if kiralama_yaz:
        yazimlar.append(yaz_belge(f"kiralamalar/{kid}", belge, sunucu_zamani=["olusturma"]))
    if stok_yaz:
        yazimlar.append(guncelle(f"stok/{belge['kiyafetId']}", {"sonKiralama": kid},
                                 artir={alan_yolu("kirada", belge["beden"]): stok_artis}))
    return commit(token, yazimlar)


def iptal(token, kid, kiyafet="k1", beden="38", stok_yaz=True):
    yazimlar = [sil(f"kiralamalar/{kid}")]
    if stok_yaz:
        yazimlar.append(guncelle(f"stok/{kiyafet}", {"sonKiralama": kid},
                                 artir={alan_yolu("kirada", beden): -1}))
    return commit(token, yazimlar)


def video(uid, kid, an, no=1, **degis):
    """videolar.{an} kaydını yazan güncelleme alanları (zaman sunucudan)."""
    kayit = {"yol": f"kiralamalar/{kid}/{an}_{no}", "uid": uid}
    kayit.update(degis)
    return {f"videolar.{an}.{k}": v for k, v in kayit.items()}


def video_ekle(token, uid, kid, an, durum=None, sunucu=True, **degis):
    veri = video(uid, kid, an, **degis)
    if durum:
        veri["durum"] = durum
    zaman = [f"videolar.{an}.zaman"] if sunucu else ()
    return commit(token, [guncelle(f"kiralamalar/{kid}", veri, sunucu_zamani=zaman)])


def main():
    sifirla()
    depo, t_depo = kullanici("depo@test.com")
    elif_, t_elif = kullanici("elif@test.com")
    can, t_can = kullanici("can@test.com")

    # Kurulum (kuralları atlayarak): yönetici, katalog, stok.
    commit(SAHIP, [
        yaz_belge(f"yoneticiler/{depo}", {"ad": "Depo"}),
        yaz_belge("kiyafetler/k1", {"ad": "Abiye", "bedenler": ["36", "38", "40"],
                                    "kira4": 1290, "kira8": 1790}),
        yaz_belge("stok/k1", {"toplam": {"36": 1, "38": 2, "40": 1},
                              "kirada": {}, "bakimda": {}}),
    ])

    # ---------- Profil ----------
    bekle("kendi profilini oluşturur",
          commit(t_elif, [yaz_belge(f"kullanicilar/{elif_}", profil("yok", "Elif"))]), True)
    bekle("başkasının profilini yazamaz",
          commit(t_can, [yaz_belge(f"kullanicilar/{elif_}", profil())]), False)
    bekle("geçersiz plan yazamaz",
          commit(t_can, [yaz_belge(f"kullanicilar/{can}", profil("vip"))]), False)
    bekle("profile 'rol' alanı ekleyemez",
          commit(t_can, [yaz_belge(f"kullanicilar/{can}", {**profil(), "rol": "yonetici"})]),
          False)
    commit(t_can, [yaz_belge(f"kullanicilar/{can}", profil("yok", "Can"))])
    bekle("kendini yönetici yapamaz",
          commit(t_can, [yaz_belge(f"yoneticiler/{can}", {"ad": "Can"})]), False)
    bekle("yönetici başkasının profilini okur", oku(t_depo, f"kullanicilar/{elif_}")[0], True)
    bekle("müşteri başkasının profilini okuyamaz", oku(t_can, f"kullanicilar/{elif_}")[0],
          False)

    # ---------- Katalog / stok ----------
    bekle("herkes kataloğu okur", oku(None, "kiyafetler/k1")[0], True)
    bekle("müşteri kataloğu değiştiremez",
          commit(t_can, [guncelle("kiyafetler/k1", {"kira4": 1})]), False)
    bekle("yönetici fiyat değiştirir",
          commit(t_depo, [guncelle("kiyafetler/k1", {"kira4": 1290})]), True)
    bekle("müşteri stok toplamını artıramaz",
          commit(t_can, [guncelle("stok/k1", artir={alan_yolu("toplam", "38"): 5})]), False)
    bekle("yönetici stok ekler",
          commit(t_depo, [guncelle("stok/k1", artir={alan_yolu("toplam", "40"): 1})]), True)

    # ---------- Kiralama açma ----------
    bekle("kiralama + stok tek batch",
          kirala(t_elif, "r1", kira_belgesi(elif_)), True)
    bekle("stok güncellemeden kiralama açamaz",
          kirala(t_elif, "r2", kira_belgesi(elif_), stok_yaz=False), False)
    bekle("kiralama olmadan stok sayacını oynatamaz",
          kirala(t_elif, "r3", kira_belgesi(elif_), kiralama_yaz=False), False)
    bekle("stok sayacını 2 artıramaz",
          kirala(t_elif, "r4", kira_belgesi(elif_), stok_artis=2), False)
    bekle("başkası adına kiralama açamaz",
          kirala(t_can, "r5", kira_belgesi(elif_)), False)
    bekle("yanlış ücretle açamaz",
          kirala(t_elif, "r6", kira_belgesi(elif_, ucret=99)), False)
    bekle("üyeliği yokken 'üyelikle' kiralayamaz",
          kirala(t_elif, "r7", kira_belgesi(elif_, uyelikle=True, ucret=99)), False)
    bekle("katalogda olmayan bedeni kiralayamaz",
          kirala(t_elif, "r8", kira_belgesi(elif_, beden="50")), False)
    bekle("2 günden yakın tarihe kiralayamaz",
          kirala(t_elif, "r9", kira_belgesi(elif_, tarih=Zaman(1))), False)
    bekle("'tamamlandi' durumunda açamaz",
          kirala(t_elif, "r10", kira_belgesi(elif_, durum="tamamlandi")), False)

    commit(t_elif, [guncelle(f"kullanicilar/{elif_}", {"plan": "gece"})])
    bekle("Gece üyesi 8 gün üyelikle kiralar",
          kirala(t_elif, "r11", kira_belgesi(elif_, uyelikle=True, gun=8, ucret=99)), True)
    bekle("Gece üyesi 4 günü üyelikle seçemez",
          kirala(t_elif, "r12", kira_belgesi(elif_, beden="36", uyelikle=True, ucret=99)),
          False)

    # 38 bedeninden 2 parça vardı, ikisi de kirada.
    bekle("stokta kalmayan bedeni kiralayamaz",
          kirala(t_can, "r13", kira_belgesi(can, musteriAd="Can")), False)
    bekle("son parçayı (36) kiralar",
          kirala(t_can, "r14", kira_belgesi(can, musteriAd="Can", beden="36")), True)
    bekle("aynı son parçayı ikinci kez kiralayamaz",
          kirala(t_elif, "r15", kira_belgesi(elif_, beden="36")), False)

    # ---------- Okuma ----------
    bekle("kendi kiralamasını okur", oku(t_elif, "kiralamalar/r1")[0], True)
    bekle("başkasının kiralamasını okuyamaz", oku(t_can, "kiralamalar/r1")[0], False)
    bekle("kendi kiralamalarını sorgular",
          sorgu(t_can, "kiralamalar", "uid", "EQUAL", can), True)
    bekle("müşteri tüm kiralamaları listeleyemez", sorgu(t_can, "kiralamalar"), False)
    bekle("yönetici tüm kiralamaları listeler", sorgu(t_depo, "kiralamalar"), True)

    # ---------- Durum ve iptal ----------
    bekle("müşteri durumu 'kargoda' yapamaz",
          commit(t_elif, [guncelle("kiralamalar/r1", {"durum": "kargoda"})]), False)
    bekle("stok iade etmeden iptal edemez",
          iptal(t_can, "r14", beden="36", stok_yaz=False), False)
    bekle("başkasının kiralamasını iptal edemez", iptal(t_can, "r1"), False)
    bekle("hazırlanan kiralamayı iptal eder (stok geri)", iptal(t_can, "r14", beden="36"),
          True)
    bekle("iptalden sonra 36 tekrar kiralanır",
          kirala(t_elif, "r16", kira_belgesi(elif_, beden="36")), True)

    # ---------- Teslim videoları: Storage ----------
    bekle("yönetici paketleme videosu yükler",
          depola_yukle(t_depo, "kiralamalar/r1/gonderim_1"), True)
    bekle("müşteri paketleme (satıcı) videosu yükleyemez",
          depola_yukle(t_elif, "kiralamalar/r1/gonderim_2"), False)
    bekle("müşteri kendi kiralamasına açılış videosu yükler",
          depola_yukle(t_elif, "kiralamalar/r1/teslimAlim_1"), True)
    bekle("başkasının kiralamasına video yükleyemez",
          depola_yukle(t_can, "kiralamalar/r1/teslimAlim_2"), False)
    bekle("video olmayan dosya yükleyemez",
          depola_yukle(t_elif, "kiralamalar/r1/teslimAlim_3", tur="image/png"), False)
    bekle("bilinmeyen adla yükleyemez",
          depola_yukle(t_elif, "kiralamalar/r1/baska_1"), False)
    bekle("yüklenen videonun üstüne yazamaz",
          depola_yukle(t_elif, "kiralamalar/r1/teslimAlim_1"), False)
    bekle("yönetici de videonun üstüne yazamaz",
          depola_yukle(t_depo, "kiralamalar/r1/gonderim_1"), False)
    bekle("müşteri videoyu silemez",
          depola_sil(t_elif, "kiralamalar/r1/teslimAlim_1"), False)
    bekle("yönetici videoyu silemez",
          depola_sil(t_depo, "kiralamalar/r1/teslimAlim_1"), False)
    bekle("müşteri kendi videosunu izler",
          depola_oku(t_elif, "kiralamalar/r1/gonderim_1"), True)
    bekle("yönetici videoyu izler",
          depola_oku(t_depo, "kiralamalar/r1/teslimAlim_1"), True)
    bekle("başkası videoyu izleyemez",
          depola_oku(t_can, "kiralamalar/r1/gonderim_1"), False)
    bekle("girişsiz izlenemez", depola_oku(None, "kiralamalar/r1/gonderim_1"), False)

    # ---------- Kargoya verme (paketleme videosu şart) ----------
    bekle("yönetici paketleme videosu olmadan kargoya veremez",
          commit(t_depo, [guncelle("kiralamalar/r1", {"durum": "kargoda"})]), False)
    bekle("müşteri paketleme videosu kaydı ekleyemez",
          video_ekle(t_elif, elif_, "r1", "gonderim"), False)
    bekle("video kaydı başka kullanıcı adına olamaz",
          video_ekle(t_depo, elif_, "r1", "gonderim"), False)
    bekle("video yolu başka kiralamayı gösteremez",
          video_ekle(t_depo, depo, "r1", "gonderim", yol="kiralamalar/r16/gonderim_1"),
          False)
    bekle("video zamanı istemciden yazılamaz",
          video_ekle(t_depo, depo, "r1", "gonderim", sunucu=False, zaman=Zaman(-5)),
          False)
    bekle("yönetici müşteri anına (teslimAlim) video ekleyemez",
          video_ekle(t_depo, depo, "r1", "teslimAlim"), False)
    bekle("yönetici paketleme videosunu ekler",
          video_ekle(t_depo, depo, "r1", "gonderim"), True)
    bekle("yönetici paketleme videosunu değiştiremez",
          video_ekle(t_depo, depo, "r1", "gonderim", no=2), False)
    bekle("yönetici videolu kiralamayı kargoya verir",
          commit(t_depo, [guncelle("kiralamalar/r1", {"durum": "kargoda"})]), True)
    bekle("kargodaki kiralama iptal edilemez", iptal(t_elif, "r1"), False)

    # ---------- Müşteri teslim alır (kutu açılış videosu şart) ----------
    bekle("müşteri teslim almadan iade bildiremez",
          video_ekle(t_elif, elif_, "r1", "iadeGonderim", durum="iadeBekleniyor"), False)
    bekle("müşteri videosuz 'teslim aldım' diyemez",
          commit(t_elif, [guncelle("kiralamalar/r1", {"durum": "teslimEdildi"})]), False)
    bekle("başkası 'teslim aldım' diyemez",
          video_ekle(t_can, can, "r1", "teslimAlim", durum="teslimEdildi"), False)
    bekle("müşteri yanlış anın videosuyla teslim alamaz",
          video_ekle(t_elif, elif_, "r1", "iadeGonderim", durum="teslimEdildi"), False)
    bekle("müşteri durumu değiştirmeden video ekleyemez",
          video_ekle(t_elif, elif_, "r1", "teslimAlim"), False)
    bekle("müşteri açılış videosuyla teslim alır",
          video_ekle(t_elif, elif_, "r1", "teslimAlim", durum="teslimEdildi"), True)
    bekle("yönetici müşterinin videosunu silemez",
          commit(t_depo, [guncelle("kiralamalar/r1", {"videolar.teslimAlim": None})]),
          False)

    # ---------- Müşteri iadeye verir (paketleme videosu şart) ----------
    bekle("müşteri videosuz iade bildiremez",
          commit(t_elif, [guncelle("kiralamalar/r1", {"durum": "iadeBekleniyor"})]), False)
    bekle("müşteri iade bildirirken ücreti değiştiremez",
          commit(t_elif, [guncelle("kiralamalar/r1",
                                   {"durum": "iadeBekleniyor", "ucret": 0,
                                    **video(elif_, "r1", "iadeGonderim")},
                                   sunucu_zamani=["videolar.iadeGonderim.zaman"])]),
          False)
    bekle("müşteri iade videosuyla 'kargoya verdim' der",
          video_ekle(t_elif, elif_, "r1", "iadeGonderim", durum="iadeBekleniyor"), True)

    # ---------- Yönetici iadeyi kapatır (açılış videosu şart) ----------
    def iade_al(hasarli=False):
        return commit(t_depo, [
            guncelle("kiralamalar/r1", {"durum": "tamamlandi", "hasarli": hasarli}),
            guncelle("stok/k1", artir={alan_yolu("kirada", "38"): -1})])

    bekle("yönetici açılış videosu olmadan iadeyi kapatamaz", iade_al(), False)
    bekle("yönetici iade açılış videosunu ekler",
          video_ekle(t_depo, depo, "r1", "iadeAlim"), True)
    bekle("yönetici iadeyi teslim alır, stok döner", iade_al(), True)
    bekle("dönen parça yeniden kiralanır",
          kirala(t_can, "r17", kira_belgesi(can, musteriAd="Can")), True)

    # Müşteri uygulamadan bildirmezse yönetici elle (videosuz) ilerletebilir.
    video_ekle(t_depo, depo, "r16", "gonderim")
    commit(t_depo, [guncelle("kiralamalar/r16", {"durum": "kargoda"})])
    bekle("yönetici müşteri adımını videosuz elle ilerletir",
          commit(t_depo, [guncelle("kiralamalar/r16", {"durum": "teslimEdildi"})]), True)
    bekle("yönetici kargoyu atlayıp videosuz 'Sende' yapamaz",
          commit(t_depo, [guncelle("kiralamalar/r17", {"durum": "teslimEdildi"})]), False)

    gecen = sum(sonuclar)
    print(f"\n{gecen}/{len(sonuclar)} test geçti")
    sys.exit(0 if gecen == len(sonuclar) else 1)


if __name__ == "__main__":
    main()
