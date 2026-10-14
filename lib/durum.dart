import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/widgets.dart';

import 'depo.dart';
import 'modeller.dart';

/// Kayıt ekranında girilen ad; hesap açılır açılmaz oluşturulan ilk profil
/// belgesine yazılır.
String? kayittaGirilenAd;

/// Giriş yapmış kullanıcının uygulama durumu. Katalog, stok, profil ve
/// kiralamalar Firestore'dan canlı dinlenir; ekranlar ChangeNotifier ile
/// yeniden çizilir.
class UygulamaDurumu extends ChangeNotifier {
  UygulamaDurumu({required this.uid, required this.eposta, Depo? depo})
    : depo = depo ?? Depo() {
    _dinle();
  }

  final String uid;
  final String eposta;
  final Depo depo;
  final List<StreamSubscription> _abonelikler = [];

  List<Kiyafet> katalog = [];
  Map<String, Stok> stoklar = {};
  final List<Kiralama> kiralamalar = [];
  Set<String> favoriler = {};
  Plan plan = Plan.yok;
  String ad = '';
  String kadinBeden = '';
  String erkekBeden = '';
  bool yonetici = false;

  bool _katalogGeldi = false;
  bool _profilGeldi = false;
  bool get hazir => _katalogGeldi && _profilGeldi;

  static const guvenceUcreti = Depo.guvenceUcreti;
  static const kargoUcreti = 0;

  void _dinle() {
    final db = depo.db;
    _abonelikler.addAll([
      depo.kiyafetler.snapshots().listen((s) {
        katalog = [for (final d in s.docs) Kiyafet.fromMap(d.id, d.data())]
          ..sort(
            (a, b) => a.id.length != b.id.length
                ? a.id.length - b.id.length
                : a.id.compareTo(b.id),
          );
        _katalogGeldi = true;
        notifyListeners();
      }),
      depo.stoklar.snapshots().listen((s) {
        stoklar = {for (final d in s.docs) d.id: Stok.fromMap(d.data())};
        notifyListeners();
      }),
      depo.kullanici(uid).snapshots().listen((s) {
        final m = s.data();
        if (m == null) {
          // İlk girişte profil belgesi oluşturulur.
          _profilYaz({
            'ad': kayittaGirilenAd ?? '',
            'kadinBeden': '',
            'erkekBeden': '',
            'plan': Plan.yok.name,
            'favoriler': <String>[],
          });
          return;
        }
        ad = m['ad'] ?? '';
        kadinBeden = m['kadinBeden'] ?? '';
        erkekBeden = m['erkekBeden'] ?? '';
        plan = Plan.values.byName(m['plan'] ?? Plan.yok.name);
        favoriler = Set<String>.from(m['favoriler'] ?? const []);
        _profilGeldi = true;
        notifyListeners();
      }),
      depo.kiralamalar.where('uid', isEqualTo: uid).snapshots().listen((s) {
        kiralamalar
          ..clear()
          ..addAll([for (final d in s.docs) Kiralama.fromMap(d.id, d.data())])
          ..sort((a, b) => b.olusturma.compareTo(a.olusturma));
        notifyListeners();
      }),
      db.doc('yoneticiler/$uid').snapshots().listen((s) {
        yonetici = s.exists;
        notifyListeners();
      }, onError: (_) {}),
    ]);
  }

  Future<void> _profilYaz(Map<String, dynamic> alanlar) =>
      depo.kullanici(uid).set(alanlar, SetOptions(merge: true));

  @override
  void dispose() {
    for (final a in _abonelikler) {
      a.cancel();
    }
    super.dispose();
  }

  Kiyafet? kiyafetBul(String id) {
    for (final k in katalog) {
      if (k.id == id) return k;
    }
    return null;
  }

  Stok stok(String kiyafetId) => stoklar[kiyafetId] ?? const Stok();

  bool favoriMi(String id) => favoriler.contains(id);

  void favoriDegistir(String id) {
    final ekle = !favoriler.contains(id);
    ekle ? favoriler.add(id) : favoriler.remove(id);
    notifyListeners();
    depo.kullanici(uid).update({
      'favoriler': ekle
          ? FieldValue.arrayUnion([id])
          : FieldValue.arrayRemove([id]),
    });
  }

  void planSec(Plan yeni) {
    plan = yeni;
    notifyListeners();
    _profilYaz({'plan': yeni.name});
  }

  void profilGuncelle({String? ad, String? kadinBeden, String? erkekBeden}) {
    if (ad != null) this.ad = ad;
    if (kadinBeden != null) this.kadinBeden = kadinBeden;
    if (erkekBeden != null) this.erkekBeden = erkekBeden;
    notifyListeners();
    _profilYaz({
      'ad': ?ad,
      'kadinBeden': ?kadinBeden,
      'erkekBeden': ?erkekBeden,
    });
  }

  UyelikHakki get _hak => UyelikHakki(plan, kiralamalar);
  bool get uyelikHakkiVar => _hak.hakVar(DateTime.now());
  String get hakAciklamasi => _hak.aciklama(DateTime.now());

  /// Kiralamayı açar. Stok o arada tükendiyse kurallar yazmayı reddeder
  /// ve [FirebaseException] fırlatılır.
  Future<void> kirala({
    required Kiyafet kiyafet,
    required String beden,
    required DateTime tarih,
    required int gun,
    required bool guvence,
    required bool uyelikle,
  }) {
    final ucret =
        (uyelikle ? 0 : kiyafet.kira(gun)) +
        (guvence ? guvenceUcreti : 0) +
        kargoUcreti;
    return depo.kirala(
      Kiralama(
        id: '',
        uid: uid,
        musteriAd: ad.isEmpty ? eposta : ad,
        kiyafetId: kiyafet.id,
        beden: beden,
        etkinlikTarihi: tarih,
        gun: gun,
        ucret: ucret,
        uyelikle: uyelikle,
        guvence: guvence,
        olusturma: DateTime.now(),
      ),
    );
  }

  Future<void> iptalEt(Kiralama k) => depo.iptalEt(k);

  Future<void> teslimAldim(Kiralama k, String videoYolu) =>
      depo.teslimAldim(k, videoYolu, uid);

  Future<void> iadeKargosunaVerildi(Kiralama k, String videoYolu) =>
      depo.iadeKargosunaVerildi(k, videoYolu, uid);
}

class DurumKapsami extends InheritedNotifier<UygulamaDurumu> {
  const DurumKapsami({
    super.key,
    required UygulamaDurumu durum,
    required super.child,
  }) : super(notifier: durum);

  static UygulamaDurumu of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<DurumKapsami>()!.notifier!;
}
