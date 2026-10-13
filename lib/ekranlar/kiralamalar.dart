import 'package:flutter/material.dart';

import '../durum.dart';
import '../katalog_verisi.dart';
import '../modeller.dart';
import '../ortak.dart';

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
                    Icon(Icons.shopping_bag_outlined,
                        size: 64, color: Colors.black26),
                    SizedBox(height: 12),
                    Text('Henüz kiralaman yok',
                        style: TextStyle(
                            fontSize: 18, fontWeight: FontWeight.w700)),
                    SizedBox(height: 4),
                    Text('Katalogdan bir kıyafet seçip tarihini gir.',
                        textAlign: TextAlign.center),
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
        child: Text(metin,
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
      );
}

class _KiralamaKarti extends StatelessWidget {
  const _KiralamaKarti(this.kira);

  final Kiralama kira;

  @override
  Widget build(BuildContext context) {
    final durum = DurumKapsami.of(context);
    final kiyafet = kiyafetBul(kira.kiyafetId);
    final adimlar = KiraDurumu.values;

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
                    child: KiyafetGorseli(kiyafet, yuvarlak: 12)),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(kiyafet.ad,
                          style: const TextStyle(
                              fontWeight: FontWeight.w700, fontSize: 16)),
                      Text('Beden ${kira.beden} · ${kira.gun} gün',
                          style: const TextStyle(color: Colors.black54)),
                      const SizedBox(height: 4),
                      Text(
                          'Etkinlik: ${tarihBicim.format(kira.etkinlikTarihi)}'),
                      Text(
                          'Teslim ${kisaTarih.format(kira.teslim)} · '
                          'İade ${kisaTarih.format(kira.iade)}',
                          style: const TextStyle(
                              color: Colors.black54, fontSize: 13)),
                      const SizedBox(height: 4),
                      Text(
                        kira.uyelikle
                            ? 'Üyelikle${kira.guvence ? ' · güvence ${tl(kira.ucret)}' : ''}'
                            : tl(kira.ucret),
                        style: const TextStyle(
                            fontWeight: FontWeight.w700, color: markaRengi),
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
                Text(kira.durum.ad,
                    style: const TextStyle(fontWeight: FontWeight.w700)),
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
                    // Kargo entegrasyonu gelene kadar süreci elle ilerletmek için.
                    TextButton.icon(
                      onPressed: () => durum.durumIlerlet(kira),
                      icon: const Icon(Icons.fast_forward, size: 18),
                      label: const Text('Demo: sonraki adım'),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _iptal(BuildContext context, UygulamaDurumu durum) async {
    final evet = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Kiralamayı iptal et?'),
        content: const Text(
            'Hazırlanma aşamasındaki kiralamalar ücretsiz iptal edilir.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Vazgeç')),
          FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('İptal et')),
        ],
      ),
    );
    if (evet == true) durum.iptalEt(kira);
  }
}
