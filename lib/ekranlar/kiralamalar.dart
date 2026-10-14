import 'package:flutter/material.dart';

import '../durum.dart';
import '../modeller.dart';
import '../ortak.dart';
import '../video.dart';

class KiralamalarEkrani extends StatelessWidget {
  const KiralamalarEkrani({super.key, this.ayriSayfa = false});

  /// Kiralama sonrası açıldığında geri tuşu gösterilir.
  final bool ayriSayfa;

  @override
  Widget build(BuildContext context) {
    final durum = DurumKapsami.of(context);
    final aktif = durum.kiralamalar.where((k) => k.aktif).toList();
    final gecmis = durum.kiralamalar.where((k) => !k.aktif).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Kiralamalarım'),
        automaticallyImplyLeading: ayriSayfa,
      ),
      body: durum.kiralamalar.isEmpty
          ? const Center(
              child: Padding(
                padding: EdgeInsets.all(32),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.shopping_bag_outlined,
                      size: 64,
                      color: Colors.black26,
                    ),
                    SizedBox(height: 12),
                    Text(
                      'Henüz kiralaman yok',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'Katalogdan bir kıyafet seçip tarihini gir.',
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
              children: [
                if (aktif.isNotEmpty) ...[
                  const _Baslik('Aktif'),
                  for (final k in aktif) _KiralamaKarti(k),
                ],
                if (gecmis.isNotEmpty) ...[
                  const _Baslik('Geçmiş'),
                  for (final k in gecmis) _KiralamaKarti(k),
                ],
              ],
            ),
    );
  }
}

class _Baslik extends StatelessWidget {
  const _Baslik(this.metin);
  final String metin;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(4, 16, 4, 8),
    child: Text(
      metin,
      style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
    ),
  );
}

class _KiralamaKarti extends StatelessWidget {
  const _KiralamaKarti(this.kira);

  final Kiralama kira;

  @override
  Widget build(BuildContext context) {
    final durum = DurumKapsami.of(context);
    final kiyafet = durum.kiyafetBul(kira.kiyafetId);
    final adimlar = KiraDurumu.values;
    if (kiyafet == null) {
      return Card(
        child: ListTile(
          title: const Text('Katalogdan kaldırılmış ürün'),
          subtitle: Text(
            '${kira.durum.ad} · ${tarihBicim.format(kira.etkinlikTarihi)}',
          ),
        ),
      );
    }

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 72,
                  height: 92,
                  child: KiyafetGorseli(kiyafet, yuvarlak: 12),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        kiyafet.ad,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 16,
                        ),
                      ),
                      Text(
                        'Beden ${kira.beden} · ${kira.gun} gün',
                        style: const TextStyle(color: Colors.black54),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Etkinlik: ${tarihBicim.format(kira.etkinlikTarihi)}',
                      ),
                      Text(
                        'Teslim ${kisaTarih.format(kira.teslim)} · '
                        'İade ${kisaTarih.format(kira.iade)}',
                        style: const TextStyle(
                          color: Colors.black54,
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        kira.uyelikle
                            ? 'Üyelikle${kira.guvence ? ' · güvence ${tl(kira.ucret)}' : ''}'
                            : tl(kira.ucret),
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          color: markaRengi,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Icon(kira.durum.ikon, color: markaRengi, size: 20),
                const SizedBox(width: 6),
                Text(
                  kira.durum.ad,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                for (var i = 0; i < adimlar.length; i++)
                  Expanded(
                    child: Container(
                      height: 5,
                      margin: const EdgeInsets.symmetric(horizontal: 2),
                      decoration: BoxDecoration(
                        color: i <= kira.durum.index
                            ? markaRengi
                            : markaRengi.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                  ),
              ],
            ),
            if (kira.gecikmeGunu(DateTime.now()) > 0)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  'İade ${kira.gecikmeGunu(DateTime.now())} gün gecikti — '
                  'lütfen en kısa sürede kargoya ver.',
                  style: const TextStyle(
                    color: Colors.red,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            if (kira.durum == KiraDurumu.tamamlandi && kira.hasarli)
              const Padding(
                padding: EdgeInsets.only(top: 8),
                child: Text(
                  'İadede hasar tespit edildi, ekibimiz seninle iletişime geçecek.',
                  style: TextStyle(color: Colors.black54, fontSize: 13),
                ),
              ),
            if (kira.videolar.isNotEmpty ||
                kira.durum.index > KiraDurumu.hazirlaniyor.index)
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: TeslimVideolari(kira),
              ),
            if (kira.durum == KiraDurumu.kargoda)
              const Padding(
                padding: EdgeInsets.only(top: 8),
                child: Text(
                  'Kargo gelince kutuyu açarken video çek. Video olmadan '
                  'teslimde olan bir hasarı sonradan bildiremezsin.',
                  style: TextStyle(color: Colors.black54, fontSize: 13),
                ),
              ),
            if (kira.aktif)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Row(
                  children: [
                    if (kira.durum == KiraDurumu.hazirlaniyor)
                      TextButton(
                        onPressed: () => _iptal(context, durum),
                        child: const Text('İptal et'),
                      ),
                    const Spacer(),
                    if (kira.durum == KiraDurumu.kargoda)
                      _VideoluEylem(
                        'Teslim aldım',
                        () => _videoyla(
                          context,
                          VideoAni.teslimAlim,
                          durum.teslimAldim,
                        ),
                      )
                    else if (kira.durum == KiraDurumu.teslimEdildi)
                      _VideoluEylem(
                        'İade kargosuna verdim',
                        () => _videoyla(
                          context,
                          VideoAni.iadeGonderim,
                          durum.iadeKargosunaVerildi,
                        ),
                      )
                    else
                      Text(
                        _sonrakiAdimMetni(kira),
                        style: const TextStyle(
                          color: Colors.black54,
                          fontSize: 13,
                        ),
                      ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  String _sonrakiAdimMetni(Kiralama k) => switch (k.durum) {
    KiraDurumu.hazirlaniyor => 'Kargoya hazırlanıyor',
    KiraDurumu.iadeBekleniyor => 'Depoya ulaşınca tamamlanır',
    _ => '',
  };

  /// Önce videoyu çekip yükler, sonra durumu videoyla birlikte değiştirir.
  Future<void> _videoyla(
    BuildContext context,
    VideoAni an,
    Future<void> Function(Kiralama, String) islem,
  ) async {
    final yol = await videoCekVeYukle(context, kira: kira, an: an);
    if (yol == null) return;
    try {
      await islem(kira, yol);
    } catch (e) {
      if (context.mounted) mesajGoster(context, hataMetni(e));
    }
  }

  Future<void> _iptal(BuildContext context, UygulamaDurumu durum) async {
    final evet = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Kiralamayı iptal et?'),
        content: const Text(
          'Hazırlanma aşamasındaki kiralamalar ücretsiz iptal edilir.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Vazgeç'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('İptal et'),
          ),
        ],
      ),
    );
    if (evet != true) return;
    try {
      await durum.iptalEt(kira);
    } catch (e) {
      if (context.mounted) mesajGoster(context, hataMetni(e));
    }
  }
}

class _VideoluEylem extends StatelessWidget {
  const _VideoluEylem(this.metin, this.onPressed);

  final String metin;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => FilledButton.tonalIcon(
    style: FilledButton.styleFrom(minimumSize: const Size(0, 40)),
    onPressed: onPressed,
    icon: const Icon(Icons.videocam_outlined, size: 18),
    label: Text(metin),
  );
}
