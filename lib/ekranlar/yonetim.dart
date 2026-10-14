import 'package:flutter/material.dart';

import '../depo.dart';
import '../durum.dart';
import '../modeller.dart';
import '../ortak.dart';
import '../video.dart';

/// Depo ekibinin paneli: gönderimler, iadeler, stok ve geçmiş.
/// Yalnızca `yoneticiler/{uid}` belgesi olan hesaplar açabilir; kurallar da
/// aynı şeyi sunucu tarafında zorlar.
class YonetimEkrani extends StatelessWidget {
  const YonetimEkrani({super.key});

  @override
  Widget build(BuildContext context) {
    final durum = DurumKapsami.of(context);
    return StreamBuilder(
      stream: durum.depo.kiralamalar
          .orderBy('olusturma', descending: true)
          .limit(300)
          .snapshots(),
      builder: (context, anlik) {
        if (anlik.hasError) {
          return Scaffold(
            appBar: AppBar(title: const Text('Yönetim')),
            body: Center(child: Text(hataMetni(anlik.error!))),
          );
        }
        if (!anlik.hasData) return const Yukleniyor();
        final hepsi = [
          for (final d in anlik.data!.docs) Kiralama.fromMap(d.id, d.data()),
        ];
        return _Panel(hepsi);
      },
    );
  }
}

class _Panel extends StatelessWidget {
  const _Panel(this.hepsi);

  final List<Kiralama> hepsi;

  @override
  Widget build(BuildContext context) {
    final durum = DurumKapsami.of(context);
    final simdi = DateTime.now();
    List<Kiralama> durumda(Set<KiraDurumu> d) =>
        hepsi.where((k) => d.contains(k.durum)).toList();

    final gonderim = durumda({KiraDurumu.hazirlaniyor, KiraDurumu.kargoda})
      ..sort((a, b) => a.teslim.compareTo(b.teslim));
    final iade = durumda({KiraDurumu.teslimEdildi, KiraDurumu.iadeBekleniyor})
      ..sort((a, b) {
        // Gecikenler en üstte, sonra iade tarihine göre.
        final g = b.gecikmeGunu(simdi).compareTo(a.gecikmeGunu(simdi));
        return g != 0 ? g : a.iade.compareTo(b.iade);
      });
    final gecmis = durumda({KiraDurumu.tamamlandi});
    final geciken = iade.where((k) => k.gecikmeGunu(simdi) > 0).length;
    final bakimda = durum.stoklar.values.fold<int>(
      0,
      (t, s) => t + s.bakimda.values.fold(0, (a, b) => a + b),
    );

    return DefaultTabController(
      length: 4,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Yönetim paneli'),
          bottom: TabBar(
            isScrollable: true,
            tabAlignment: TabAlignment.start,
            tabs: [
              Tab(text: 'Gönderim (${gonderim.length})'),
              Tab(text: 'İade (${iade.length})'),
              const Tab(text: 'Stok'),
              const Tab(text: 'Geçmiş'),
            ],
          ),
        ),
        body: Column(
          children: [
            _OzetSeridi([
              (
                'Hazırlanacak',
                durumda({KiraDurumu.hazirlaniyor}).length,
                Icons.inventory_2_outlined,
                false,
              ),
              (
                'Müşteride',
                durumda({KiraDurumu.teslimEdildi}).length,
                Icons.checkroom,
                false,
              ),
              ('Geciken', geciken, Icons.warning_amber_rounded, geciken > 0),
              ('Bakımda', bakimda, Icons.build_outlined, false),
            ]),
            Expanded(
              child: TabBarView(
                children: [
                  _SiparisListesi(
                    gonderim,
                    bosMetin: 'Gönderilecek sipariş yok.',
                  ),
                  _SiparisListesi(iade, bosMetin: 'Bekleyen iade yok.'),
                  const _StokSekmesi(),
                  _SiparisListesi(
                    gecmis,
                    bosMetin: 'Henüz tamamlanan kiralama yok.',
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OzetSeridi extends StatelessWidget {
  const _OzetSeridi(this.ogeler);

  final List<(String, int, IconData, bool)> ogeler;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
      child: Row(
        children: [
          for (final (ad, sayi, ikon, uyari) in ogeler)
            Expanded(
              child: Card(
                color: uyari ? const Color(0xFFFDECEC) : null,
                margin: const EdgeInsets.symmetric(horizontal: 4),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  child: Column(
                    children: [
                      Icon(
                        ikon,
                        size: 20,
                        color: uyari ? Colors.red : markaRengi,
                      ),
                      Text(
                        '$sayi',
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        ad,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          color: Colors.black54,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _SiparisListesi extends StatelessWidget {
  const _SiparisListesi(this.liste, {required this.bosMetin});

  final List<Kiralama> liste;
  final String bosMetin;

  @override
  Widget build(BuildContext context) {
    if (liste.isEmpty) {
      return Center(
        child: Text(bosMetin, style: const TextStyle(color: Colors.black54)),
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      itemCount: liste.length,
      itemBuilder: (context, i) => _SiparisKarti(liste[i]),
    );
  }
}

class _SiparisKarti extends StatefulWidget {
  const _SiparisKarti(this.kira);

  final Kiralama kira;

  @override
  State<_SiparisKarti> createState() => _SiparisKartiDurumu();
}

class _SiparisKartiDurumu extends State<_SiparisKarti> {
  bool _bekliyor = false;

  Kiralama get kira => widget.kira;

  Future<void> _yap(Future<void> Function() islem) async {
    setState(() => _bekliyor = true);
    try {
      await islem();
    } catch (e) {
      if (mounted) mesajGoster(context, hataMetni(e));
    } finally {
      if (mounted) setState(() => _bekliyor = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final durum = DurumKapsami.of(context);
    final depo = durum.depo;
    final kiyafet = durum.kiyafetBul(kira.kiyafetId);
    final simdi = DateTime.now();
    final bugun = DateTime(simdi.year, simdi.month, simdi.day);
    final gecikme = kira.gecikmeGunu(simdi);
    // Kargo 1 günde ulaşıyor; teslimden bir gün önce yola çıkmalı.
    final kargoSonGun = kira.teslim.subtract(const Duration(days: 1));
    final acil =
        kira.durum == KiraDurumu.hazirlaniyor && !kargoSonGun.isAfter(bugun);
    final gecikmeUcreti = kiyafet == null
        ? 0
        : (kiyafet.kira(kira.gun) * 0.15 * gecikme).round();

    final paketVideosu = kira.videoVar(VideoAni.gonderim);
    final iadeVideosu = kira.videoVar(VideoAni.iadeAlim);
    final eylemler = <Widget>[
      if (kira.durum == KiraDurumu.hazirlaniyor) ...[
        TextButton(
          onPressed: _bekliyor ? null : () => _iptalSor(durum),
          child: const Text('İptal'),
        ),
        if (!paketVideosu)
          _Eylem(
            'Paketleme videosu',
            Icons.videocam_outlined,
            _bekliyor ? null : () => _videoCek(durum, VideoAni.gonderim),
          ),
        _Eylem(
          'Kargoya verildi',
          Icons.local_shipping_outlined,
          _bekliyor || !paketVideosu
              ? null
              : () => _yap(() => depo.durumAyarla(kira, KiraDurumu.kargoda)),
        ),
      ],
      // Müşteri uygulamadan bildirmezse elle ilerletilebilir; bu durumda
      // müşteri tarafının videosu olmaz.
      if (kira.durum == KiraDurumu.kargoda)
        TextButton(
          onPressed: _bekliyor
              ? null
              : () => _videosuzIlerlet(depo, KiraDurumu.teslimEdildi),
          child: const Text('Videosuz: teslim edildi'),
        ),
      if (kira.durum == KiraDurumu.teslimEdildi)
        TextButton(
          onPressed: _bekliyor
              ? null
              : () => _videosuzIlerlet(depo, KiraDurumu.iadeBekleniyor),
          child: const Text('Videosuz: iade kargoda'),
        ),
      if (kira.durum == KiraDurumu.iadeBekleniyor) ...[
        if (!iadeVideosu)
          _Eylem(
            'İade açılış videosu',
            Icons.videocam_outlined,
            _bekliyor ? null : () => _videoCek(durum, VideoAni.iadeAlim),
          ),
        TextButton.icon(
          onPressed: _bekliyor || !iadeVideosu
              ? null
              : () => _yap(() => depo.iadeTeslimAl(kira, hasarli: true)),
          icon: const Icon(Icons.build_outlined, size: 18),
          label: const Text('Hasarlı'),
        ),
        _Eylem(
          'Sağlam teslim alındı',
          Icons.check,
          _bekliyor || !iadeVideosu
              ? null
              : () => _yap(() => depo.iadeTeslimAl(kira, hasarli: false)),
        ),
      ],
    ];

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: gecikme > 0 || acil
            ? const BorderSide(color: Colors.red, width: 1.5)
            : BorderSide.none,
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 56,
                  height: 70,
                  child: kiyafet == null
                      ? const Icon(Icons.help_outline)
                      : KiyafetGorseli(kiyafet, yuvarlak: 10),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${kiyafet?.ad ?? kira.kiyafetId} · ${kira.beden}',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      Text(
                        '${kira.musteriAd} · ${kira.uyelikle ? 'üyelik' : tl(kira.ucret)}'
                        '${kira.guvence ? ' · güvenceli' : ''}',
                        style: const TextStyle(color: Colors.black54),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Teslim ${kisaTarih.format(kira.teslim)} · '
                        'Etkinlik ${kisaTarih.format(kira.etkinlikTarihi)} · '
                        'İade ${kisaTarih.format(kira.iade)}',
                        style: const TextStyle(fontSize: 13),
                      ),
                    ],
                  ),
                ),
                _DurumEtiketi(kira),
              ],
            ),
            if (acil)
              const _Uyari('Bugün kargoya verilmeli, yoksa teslim gecikir.'),
            if (gecikme > 0)
              _Uyari(
                'İade $gecikme gün gecikti · gecikme bedeli ${tl(gecikmeUcreti)}',
              ),
            if (kira.durum == KiraDurumu.tamamlandi && kira.hasarli)
              const _Uyari('Hasarlı döndü, parça bakıma ayrıldı.'),
            if (kira.videolar.isNotEmpty ||
                kira.durum.index > KiraDurumu.hazirlaniyor.index)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: TeslimVideolari(kira),
              ),
            if (eylemler.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Wrap(
                  alignment: WrapAlignment.end,
                  spacing: 8,
                  runSpacing: 4,
                  children: eylemler,
                ),
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _videoCek(UygulamaDurumu durum, VideoAni an) async {
    final yol = await videoCekVeYukle(context, kira: kira, an: an);
    if (yol == null) return;
    await _yap(() => durum.depo.videoEkle(kira, an, yol, durum.uid));
  }

  Future<void> _videosuzIlerlet(Depo depo, KiraDurumu yeni) async {
    final evet = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Videosuz ilerlet?'),
        content: const Text(
          'Müşteri bu adımı uygulamadan videoyla bildirmedi. Elle '
          'ilerletirsen bu adımın videosu hiç olmayacak.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Vazgeç'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(0, 44)),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('İlerlet'),
          ),
        ],
      ),
    );
    if (evet == true) await _yap(() => depo.durumAyarla(kira, yeni));
  }

  Future<void> _iptalSor(UygulamaDurumu durum) async {
    final evet = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Siparişi iptal et?'),
        content: const Text(
          'Parça stoğa geri döner. Müşteriye ayrıca bilgi vermeyi unutma.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Vazgeç'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(0, 44)),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('İptal et'),
          ),
        ],
      ),
    );
    if (evet == true) await _yap(() => durum.depo.iptalEt(kira));
  }
}

class _Eylem extends StatelessWidget {
  const _Eylem(this.metin, this.ikon, this.onPressed);

  final String metin;
  final IconData ikon;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => FilledButton.tonalIcon(
    style: FilledButton.styleFrom(minimumSize: const Size(0, 40)),
    onPressed: onPressed,
    icon: Icon(ikon, size: 18),
    label: Text(metin),
  );
}

class _DurumEtiketi extends StatelessWidget {
  const _DurumEtiketi(this.kira);

  final Kiralama kira;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
    decoration: BoxDecoration(
      color: markaRengi.withValues(alpha: 0.08),
      borderRadius: BorderRadius.circular(8),
    ),
    child: Text(
      kira.durum == KiraDurumu.teslimEdildi ? 'Müşteride' : kira.durum.ad,
      style: const TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w600,
        color: markaRengi,
      ),
    ),
  );
}

class _Uyari extends StatelessWidget {
  const _Uyari(this.metin);

  final String metin;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 8),
    child: Row(
      children: [
        const Icon(Icons.warning_amber_rounded, color: Colors.red, size: 18),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            metin,
            style: const TextStyle(
              color: Colors.red,
              fontWeight: FontWeight.w600,
              fontSize: 13,
            ),
          ),
        ),
      ],
    ),
  );
}

// ---------------- Stok ----------------

class _StokSekmesi extends StatelessWidget {
  const _StokSekmesi();

  @override
  Widget build(BuildContext context) {
    final durum = DurumKapsami.of(context);
    if (durum.katalog.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'Katalog boş. Örnek veri için: python tool/ornek_veri.py',
            textAlign: TextAlign.center,
          ),
        ),
      );
    }
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        for (final k in durum.katalog) _StokKarti(k, durum.stok(k.id)),
      ],
    );
  }
}

class _StokKarti extends StatelessWidget {
  const _StokKarti(this.kiyafet, this.stok);

  final Kiyafet kiyafet;
  final Stok stok;

  @override
  Widget build(BuildContext context) {
    final depo = DurumKapsami.of(context).depo;
    final toplam = kiyafet.bedenler.fold(
      0,
      (t, b) => t + (stok.toplam[b] ?? 0),
    );
    final kirada = kiyafet.bedenler.fold(
      0,
      (t, b) => t + (stok.kirada[b] ?? 0),
    );

    Future<void> yap(Future<void> Function() islem) async {
      try {
        await islem();
      } catch (e) {
        if (context.mounted) mesajGoster(context, hataMetni(e));
      }
    }

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: ExpansionTile(
        shape: const Border(),
        leading: SizedBox(
          width: 40,
          height: 50,
          child: KiyafetGorseli(kiyafet, yuvarlak: 8),
        ),
        title: Text(
          kiyafet.ad,
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        subtitle: Text(
          '$toplam parça · $kirada kirada · '
          'doluluk %${toplam == 0 ? 0 : (kirada * 100 / toplam).round()}',
        ),
        childrenPadding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
        children: [
          for (final b in kiyafet.bedenler)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 2),
              child: Row(
                children: [
                  SizedBox(
                    width: 40,
                    child: Text(
                      b,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      '${stok.musait(b)} müsait · ${stok.kirada[b] ?? 0} kirada'
                      '${(stok.bakimda[b] ?? 0) > 0 ? ' · ${stok.bakimda[b]} bakımda' : ''}',
                      style: TextStyle(
                        color: stok.musait(b) <= 0 ? Colors.red : null,
                      ),
                    ),
                  ),
                  if ((stok.bakimda[b] ?? 0) > 0)
                    IconButton(
                      tooltip: 'Bakımdan döndü',
                      onPressed: () =>
                          yap(() => depo.bakimdanDondu(kiyafet.id, b)),
                      icon: const Icon(Icons.build_circle_outlined),
                    ),
                  IconButton(
                    tooltip: 'Bir parça çıkar',
                    // Kiradaki parçalar stoktan düşülemez.
                    onPressed: stok.musait(b) > 0
                        ? () => yap(() => depo.stokEkle(kiyafet.id, b, -1))
                        : null,
                    icon: const Icon(Icons.remove_circle_outline),
                  ),
                  Text(
                    '${stok.toplam[b] ?? 0}',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  IconButton(
                    tooltip: 'Bir parça ekle',
                    onPressed: () => yap(() => depo.stokEkle(kiyafet.id, b, 1)),
                    icon: const Icon(Icons.add_circle_outline),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
