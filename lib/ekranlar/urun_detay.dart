import 'package:flutter/material.dart';

import '../durum.dart';
import '../modeller.dart';
import '../ortak.dart';
import 'kiralamalar.dart';
import 'uyelik.dart';

class UrunDetayEkrani extends StatefulWidget {
  const UrunDetayEkrani({super.key, required this.kiyafet});

  final Kiyafet kiyafet;

  @override
  State<UrunDetayEkrani> createState() => _UrunDetayEkraniDurumu();
}

class _UrunDetayEkraniDurumu extends State<UrunDetayEkrani> {
  String? _beden;
  DateTime? _tarih;
  int _gun = 4;
  bool _guvence = true;
  bool? _uyelikle;
  bool _gonderiliyor = false;

  Kiyafet get k => widget.kiyafet;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_beden == null) {
      final durum = DurumKapsami.of(context);
      final kayitli = k.cinsiyet == Cinsiyet.kadin
          ? durum.kadinBeden
          : durum.erkekBeden;
      if (k.bedenler.contains(kayitli) &&
          durum.stok(k.id).musait(kayitli) > 0) {
        _beden = kayitli;
      }
    }
  }

  Future<void> _tarihSec() async {
    final bugun = DateTime.now();
    final secilen = await showDatePicker(
      context: context,
      // Kargo ve hazırlık için en erken 3 gün sonrası.
      firstDate: DateTime(bugun.year, bugun.month, bugun.day + 3),
      lastDate: bugun.add(const Duration(days: 180)),
      initialDate: _tarih ?? DateTime(bugun.year, bugun.month, bugun.day + 7),
      helpText: 'Etkinlik tarihi',
    );
    if (secilen != null) setState(() => _tarih = secilen);
  }

  @override
  Widget build(BuildContext context) {
    final durum = DurumKapsami.of(context);
    final tema = Theme.of(context);
    final uyelikle =
        (_uyelikle ?? durum.uyelikHakkiVar) && durum.uyelikHakkiVar;
    final gun = uyelikle ? durum.plan.gun : _gun;
    final kiraUcreti = uyelikle ? 0 : k.kira(gun);
    final toplam = kiraUcreti + (_guvence ? UygulamaDurumu.guvenceUcreti : 0);
    final stok = durum.stok(k.id);
    // Seçili beden bu arada tükendiyse seçimi kaldır.
    if (_beden != null && stok.musait(_beden!) <= 0) _beden = null;
    final tukendi = k.bedenler.every((b) => stok.musait(b) <= 0);

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 420,
            pinned: true,
            actions: [
              IconButton(
                onPressed: () => durum.favoriDegistir(k.id),
                icon: Icon(
                  durum.favoriMi(k.id) ? Icons.favorite : Icons.favorite_border,
                  color: markaRengi,
                ),
              ),
            ],
            flexibleSpace: FlexibleSpaceBar(
              background: Hero(
                tag: 'gorsel-${k.id}',
                child: KiyafetGorseli(k, yuvarlak: 0),
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 120),
            sliver: SliverList.list(
              children: [
                Text(
                  k.marka.toUpperCase(),
                  style: tema.textTheme.labelMedium?.copyWith(
                    letterSpacing: 1.4,
                    color: Colors.black54,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  k.ad,
                  style: tema.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    const Icon(Icons.star_rounded, color: altinRengi, size: 20),
                    Text(
                      ' ${k.puan.toStringAsFixed(1)}',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    Text(
                      '  (${k.yorumSayisi} değerlendirme)',
                      style: const TextStyle(color: Colors.black54),
                    ),
                    const Spacer(),
                    Text('Mağaza fiyatı ', style: tema.textTheme.bodySmall),
                    Text(
                      tl(k.perakende),
                      style: const TextStyle(
                        decoration: TextDecoration.lineThrough,
                        color: Colors.black45,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final e in k.etkinlikler)
                      Chip(
                        avatar: Icon(e.ikon, size: 16, color: markaRengi),
                        label: Text(e.ad),
                        visualDensity: VisualDensity.compact,
                      ),
                    Chip(
                      avatar: CircleAvatar(backgroundColor: k.renk),
                      label: Text(k.renkAdi),
                      visualDensity: VisualDensity.compact,
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(k.aciklama, style: tema.textTheme.bodyLarge),
                _baslik('Beden'),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final b in k.bedenler)
                      ChoiceChip(
                        label: Text(
                          b,
                          style: stok.musait(b) > 0
                              ? null
                              : const TextStyle(
                                  decoration: TextDecoration.lineThrough,
                                ),
                        ),
                        selected: _beden == b,
                        onSelected: stok.musait(b) > 0
                            ? (_) => setState(() => _beden = b)
                            : null,
                      ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  tukendi
                      ? 'Bu kıyafetin tüm bedenleri şu an kirada. '
                            'Favorilere ekle, dönünce tekrar bak.'
                      : _beden != null && stok.musait(_beden!) == 1
                      ? 'Bu bedenden son 1 parça kaldı!'
                      : 'Beden uymazsa yedek bedeni ücretsiz gönderiyoruz.',
                  style: TextStyle(
                    color:
                        tukendi || (_beden != null && stok.musait(_beden!) == 1)
                        ? markaRengi
                        : Colors.black54,
                    fontSize: 13,
                  ),
                ),
                _baslik('Etkinlik tarihi'),
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.event, color: markaRengi),
                    title: Text(
                      _tarih == null ? 'Tarih seç' : tarihBicim.format(_tarih!),
                    ),
                    subtitle: _tarih == null
                        ? const Text('En erken 3 gün sonrası')
                        : Text(
                            'Teslim: ${kisaTarih.format(_tarih!.subtract(const Duration(days: 2)))}'
                            ' · İade: ${kisaTarih.format(_tarih!.add(Duration(days: gun - 2)))}',
                          ),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: _tarihSec,
                  ),
                ),
                if (durum.plan != Plan.yok) ...[
                  const SizedBox(height: 8),
                  Card(
                    child: SwitchListTile(
                      value: uyelikle,
                      onChanged: durum.uyelikHakkiVar
                          ? (v) => setState(() => _uyelikle = v)
                          : null,
                      title: Text('${durum.plan.ad} üyelik hakkımla kirala'),
                      subtitle: Text(durum.hakAciklamasi),
                    ),
                  ),
                ],
                _baslik('Kiralama süresi'),
                SegmentedButton<int>(
                  segments: [
                    ButtonSegment(
                      value: 4,
                      label: Text('4 gün · ${tl(k.kira4)}'),
                    ),
                    ButtonSegment(
                      value: 8,
                      label: Text('8 gün · ${tl(k.kira8)}'),
                    ),
                  ],
                  selected: {gun},
                  onSelectionChanged: uyelikle
                      ? null
                      : (s) => setState(() => _gun = s.first),
                ),
                if (uyelikle)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      'Üyeliğinde süre ${durum.plan.gun} gün olarak gelir.',
                      style: const TextStyle(
                        color: Colors.black54,
                        fontSize: 13,
                      ),
                    ),
                  ),
                const SizedBox(height: 12),
                Card(
                  child: SwitchListTile(
                    value: _guvence,
                    onChanged: (v) => setState(() => _guvence = v),
                    title: Text(
                      'Hasar güvencesi (+${tl(UygulamaDurumu.guvenceUcreti)})',
                    ),
                    subtitle: const Text(
                      'Leke, küçük yırtık ve fermuar arızalarında ek ücret ödemezsin.',
                    ),
                  ),
                ),
                if (durum.plan == Plan.yok)
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: OutlinedButton.icon(
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const UyelikEkrani()),
                      ),
                      icon: const Icon(Icons.workspace_premium_outlined),
                      label: Text(
                        'Üye ol, bu kıyafeti ayda ${tl(Plan.mini.aylik)}\'ye giy',
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Container(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
          decoration: BoxDecoration(
            color: Colors.white,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.06),
                blurRadius: 12,
              ),
            ],
          ),
          child: Row(
            children: [
              Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Toplam', style: TextStyle(color: Colors.black54)),
                  Text(
                    tl(toplam),
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
              const SizedBox(width: 16),
              Expanded(
                child: FilledButton(
                  onPressed: tukendi || _gonderiliyor
                      ? null
                      : () => _onayla(durum, gun, uyelikle, toplam),
                  child: _gonderiliyor
                      ? const SizedBox.square(
                          dimension: 22,
                          child: CircularProgressIndicator(strokeWidth: 2.5),
                        )
                      : Text(tukendi ? 'Tükendi' : 'Kirala'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _baslik(String metin) => Padding(
    padding: const EdgeInsets.only(top: 24, bottom: 10),
    child: Text(
      metin,
      style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
    ),
  );

  Future<void> _onayla(
    UygulamaDurumu durum,
    int gun,
    bool uyelikle,
    int toplam,
  ) async {
    final eksik = _beden == null
        ? 'Lütfen bedenini seç.'
        : _tarih == null
        ? 'Lütfen etkinlik tarihini seç.'
        : null;
    if (eksik != null) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(eksik)));
      return;
    }
    final onay = await showModalBottomSheet<bool>(
      context: context,
      showDragHandle: true,
      builder: (context) => Padding(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Kiralama özeti',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 12),
            _satir('Kıyafet', '${k.ad} · ${_beden!}'),
            _satir('Etkinlik', tarihBicim.format(_tarih!)),
            _satir('Süre', '$gun gün'),
            _satir('Kiralama', uyelikle ? 'Üyelikten (0 ₺)' : tl(k.kira(gun))),
            if (_guvence)
              _satir('Hasar güvencesi', tl(UygulamaDurumu.guvenceUcreti)),
            _satir('Kargo ve kuru temizleme', 'Ücretsiz'),
            const Divider(height: 24),
            _satir('Toplam', tl(toplam), kalin: true),
            const SizedBox(height: 8),
            const Text(
              'Demo sürüm: gerçek ödeme alınmaz.',
              style: TextStyle(color: Colors.black54, fontSize: 12),
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(toplam == 0 ? 'Onayla' : '${tl(toplam)} öde'),
            ),
          ],
        ),
      ),
    );
    if (onay != true || !mounted) return;
    setState(() => _gonderiliyor = true);
    try {
      await durum.kirala(
        kiyafet: k,
        beden: _beden!,
        tarih: _tarih!,
        gun: gun,
        guvence: _guvence,
        uyelikle: uyelikle,
      );
    } catch (e) {
      if (mounted) {
        setState(() => _gonderiliyor = false);
        mesajGoster(context, hataMetni(e));
      }
      return;
    }
    if (!mounted) return;
    setState(() => _gonderiliyor = false);
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        icon: const Icon(Icons.celebration, color: markaRengi, size: 40),
        title: const Text('Kiralaman alındı!'),
        content: Text(
          '${k.ad}, ${kisaTarih.format(_tarih!.subtract(const Duration(days: 2)))} '
          'tarihinde kapında olacak.',
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Harika'),
          ),
        ],
      ),
    );
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => const KiralamalarEkrani(ayriSayfa: true),
      ),
    );
  }

  Widget _satir(String sol, String sag, {bool kalin = false}) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(
      children: [
        Text(
          sol,
          style: TextStyle(
            color: kalin ? null : Colors.black54,
            fontWeight: kalin ? FontWeight.w800 : null,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            sag,
            textAlign: TextAlign.right,
            style: TextStyle(
              fontWeight: kalin ? FontWeight.w800 : FontWeight.w600,
            ),
          ),
        ),
      ],
    ),
  );
}
