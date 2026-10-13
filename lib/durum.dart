import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'modeller.dart';

/// Uygulamanın tüm durumu. Şimdilik cihazda saklanıyor; Firebase'e
/// geçince aynı arayüz korunup içi değiştirilecek.
class UygulamaDurumu extends ChangeNotifier {
  SharedPreferences? _prefs;

  final Set<String> favoriler = {};
  final List<Kiralama> kiralamalar = [];
  Plan plan = Plan.yok;
  String ad = '';
  String kadinBeden = '';
  String erkekBeden = '';

  static const guvenceUcreti = 99;
  static const kargoUcreti = 0;

  Future<void> yukle() async {
    _prefs = await SharedPreferences.getInstance();
    final p = _prefs!;
    favoriler.addAll(p.getStringList('favoriler') ?? []);
    plan = Plan.values.byName(p.getString('plan') ?? Plan.yok.name);
    ad = p.getString('ad') ?? '';
    kadinBeden = p.getString('kadinBeden') ?? '';
    erkekBeden = p.getString('erkekBeden') ?? '';
    final ham = p.getString('kiralamalar');
    if (ham != null) {
      kiralamalar.addAll((jsonDecode(ham) as List)
          .map((e) => Kiralama.fromJson(e as Map<String, dynamic>)));
    }
  }

  void _kaydet() {
    final p = _prefs;
    if (p == null) return;
    p.setStringList('favoriler', favoriler.toList());
    p.setString('plan', plan.name);
    p.setString('ad', ad);
    p.setString('kadinBeden', kadinBeden);
    p.setString('erkekBeden', erkekBeden);
    p.setString('kiralamalar',
        jsonEncode(kiralamalar.map((k) => k.toJson()).toList()));
  }

  void _degisti() {
    _kaydet();
    notifyListeners();
  }

  bool favoriMi(String id) => favoriler.contains(id);

  void favoriDegistir(String id) {
    favoriler.contains(id) ? favoriler.remove(id) : favoriler.add(id);
    _degisti();
  }

  void planSec(Plan yeni) {
    plan = yeni;
    _degisti();
  }

  void profilGuncelle({String? ad, String? kadinBeden, String? erkekBeden}) {
    if (ad != null) this.ad = ad;
    if (kadinBeden != null) this.kadinBeden = kadinBeden;
    if (erkekBeden != null) this.erkekBeden = erkekBeden;
    _degisti();
  }

  /// Bu ay üyelikle yapılan kiralama sayısı (id oluşturma zamanıdır).
  int get buAyKullanilan {
    final simdi = DateTime.now();
    return kiralamalar.where((k) {
      if (!k.uyelikle) return false;
      final t = DateTime.fromMillisecondsSinceEpoch(int.parse(k.id));
      return t.year == simdi.year && t.month == simdi.month;
    }).length;
  }

  int get aktifUyelikKiralamasi =>
      kiralamalar.where((k) => k.uyelikle && k.aktif).length;

  /// Üyelik hakkıyla yeni bir parça kiralanabilir mi?
  bool get uyelikHakkiVar {
    switch (plan) {
      case Plan.yok:
        return false;
      case Plan.sinirsiz:
        return aktifUyelikKiralamasi < 2;
      case Plan.mini:
      case Plan.gece:
        return buAyKullanilan < plan.aylikHak;
    }
  }

  String get hakAciklamasi {
    switch (plan) {
      case Plan.yok:
        return 'Üyeliğin yok';
      case Plan.sinirsiz:
        return 'Elinde ${2 - aktifUyelikKiralamasi} boş yer var';
      case Plan.mini:
      case Plan.gece:
        final kalan = (plan.aylikHak - buAyKullanilan).clamp(0, 99);
        return 'Bu ay $kalan kiralama hakkın kaldı';
    }
  }

  Kiralama kirala({
    required Kiyafet kiyafet,
    required String beden,
    required DateTime tarih,
    required int gun,
    required bool guvence,
    required bool uyelikle,
  }) {
    final ucret = (uyelikle ? 0 : kiyafet.kira(gun)) +
        (guvence ? guvenceUcreti : 0) +
        kargoUcreti;
    final k = Kiralama(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      kiyafetId: kiyafet.id,
      beden: beden,
      etkinlikTarihi: tarih,
      gun: gun,
      ucret: ucret,
      uyelikle: uyelikle,
      guvence: guvence,
    );
    kiralamalar.insert(0, k);
    _degisti();
    return k;
  }

  /// Demo: kargo sürecini bir adım ilerletir.
  void durumIlerlet(Kiralama k) {
    final i = k.durum.index;
    if (i < KiraDurumu.values.length - 1) {
      k.durum = KiraDurumu.values[i + 1];
      _degisti();
    }
  }

  void iptalEt(Kiralama k) {
    kiralamalar.remove(k);
    _degisti();
  }
}

class DurumKapsami extends InheritedNotifier<UygulamaDurumu> {
  const DurumKapsami({
    super.key,
    required UygulamaDurumu durum,
    required super.child,
  }) : super(notifier: durum);

  static UygulamaDurumu of(BuildContext context) => context
      .dependOnInheritedWidgetOfExactType<DurumKapsami>()!
      .notifier!;
}
