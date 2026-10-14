import 'package:flutter/material.dart';

import '../durum.dart';
import '../modeller.dart';
import '../ortak.dart';

class UyelikEkrani extends StatelessWidget {
  const UyelikEkrani({super.key});

  static const _ozellikler = {
    Plan.mini: [
      'Ayda 1 parça, 4 gün kullanım',
      'Ücretsiz kargo ve kuru temizleme',
      'Beden değişimi ücretsiz',
    ],
    Plan.gece: [
      'Ayda 2 parça, 8 gün kullanım',
      'Ücretsiz kargo ve kuru temizleme',
      'Yeni gelenlere 48 saat erken erişim',
    ],
    Plan.sinirsiz: [
      'Aynı anda 2 parça, sınırsız değişim',
      'Ücretsiz kargo ve kuru temizleme',
      'Beğendiğini %40 indirimle satın al',
      'Kişisel stil danışmanı',
    ],
  };

  @override
  Widget build(BuildContext context) {
    final durum = DurumKapsami.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Üyelik')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(4, 4, 4, 16),
            child: Text(
              'Bir abiyeyi bir kez giymek için binlerce lira ödeme. '
              'Üye ol, her davete farklı bir kıyafetle git.',
              style: TextStyle(fontSize: 16, color: Colors.black87),
            ),
          ),
          for (final plan in [Plan.mini, Plan.gece, Plan.sinirsiz])
            _PlanKarti(
              plan: plan,
              ozellikler: _ozellikler[plan]!,
              secili: durum.plan == plan,
              onerilen: plan == Plan.gece,
              onSec: () => _sec(context, durum, plan),
            ),
          if (durum.plan != Plan.yok)
            TextButton(
              onPressed: () => _sec(context, durum, Plan.yok),
              child: const Text('Üyeliği iptal et'),
            ),
          const SizedBox(height: 8),
          const Text(
            'İstediğin zaman iptal edebilirsin, taahhüt yok. '
            'Demo sürümde gerçek ödeme alınmaz.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.black54, fontSize: 13),
          ),
        ],
      ),
    );
  }

  Future<void> _sec(
    BuildContext context,
    UygulamaDurumu durum,
    Plan plan,
  ) async {
    final iptal = plan == Plan.yok;
    final evet = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(iptal ? 'Üyelik iptal edilsin mi?' : '${plan.ad} planı'),
        content: Text(
          iptal
              ? 'Dönem sonuna kadar haklarını kullanmaya devam edersin.'
              : 'Aylık ${tl(plan.aylik)} ödeyeceksin. Onaylıyor musun?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Vazgeç'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(iptal ? 'İptal et' : 'Üye ol'),
          ),
        ],
      ),
    );
    if (evet != true) return;
    durum.planSec(plan);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          iptal ? 'Üyeliğin iptal edildi.' : '${plan.ad} üyeliğin başladı 🎉',
        ),
      ),
    );
  }
}

class _PlanKarti extends StatelessWidget {
  const _PlanKarti({
    required this.plan,
    required this.ozellikler,
    required this.secili,
    required this.onerilen,
    required this.onSec,
  });

  final Plan plan;
  final List<String> ozellikler;
  final bool secili;
  final bool onerilen;
  final VoidCallback onSec;

  @override
  Widget build(BuildContext context) {
    final koyu = onerilen;
    final yazi = koyu ? Colors.white : const Color(0xFF2A1A26);
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: koyu ? null : Colors.white,
        gradient: koyu
            ? const LinearGradient(
                colors: [markaRengi, Color(0xFF3B1838)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              )
            : null,
        borderRadius: BorderRadius.circular(22),
        border: secili ? Border.all(color: altinRengi, width: 2.5) : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                plan.ad,
                style: TextStyle(
                  color: yazi,
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(width: 8),
              if (onerilen)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: altinRengi,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Text(
                    'En popüler',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                  ),
                ),
              const Spacer(),
              Text.rich(
                TextSpan(
                  children: [
                    TextSpan(
                      text: tl(plan.aylik),
                      style: TextStyle(
                        color: yazi,
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    TextSpan(
                      text: ' /ay',
                      style: TextStyle(color: yazi.withValues(alpha: 0.7)),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          for (final o in ozellikler)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 3),
              child: Row(
                children: [
                  Icon(
                    Icons.check_circle,
                    size: 18,
                    color: koyu ? altinRengi : markaRengi,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(o, style: TextStyle(color: yazi)),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 14),
          secili
              ? OutlinedButton.icon(
                  onPressed: null,
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(48),
                  ),
                  icon: Icon(Icons.check, color: yazi),
                  label: Text('Mevcut planın', style: TextStyle(color: yazi)),
                )
              : FilledButton(
                  onPressed: onSec,
                  style: koyu
                      ? FilledButton.styleFrom(
                          backgroundColor: altinRengi,
                          foregroundColor: const Color(0xFF2A1A26),
                        )
                      : null,
                  child: Text('${plan.ad} planını seç'),
                ),
        ],
      ),
    );
  }
}
