import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:video_player/video_player.dart';

import 'depo.dart';
import 'durum.dart';
import 'modeller.dart';
import 'ortak.dart';

/// Teslim videoları: malın el değiştirdiği her anda çekilen, sonradan
/// değiştirilemeyen kanıt kayıtları.

const _enUzunCekim = Duration(minutes: 3);
final _zamanBicim = DateFormat('d MMM y HH:mm', 'tr_TR');

String _ipucu(VideoAni an) => switch (an) {
  VideoAni.teslimAlim || VideoAni.iadeAlim =>
    'Kutuyu açmadan önce kargo etiketini ve bandı göster, sonra '
        'kaydı durdurmadan kutuyu aç.',
  VideoAni.gonderim || VideoAni.iadeGonderim =>
    'Kıyafeti gösterdikten sonra kaydı durdurmadan kutuya koy, kapat '
        've bantla.',
};

/// Çekim yönergesini gösterir, kamerayı açar ve videoyu yükler. Yüklenen
/// dosyanın yolunu döndürür; vazgeçilirse ya da hata olursa null.
Future<String?> videoCekVeYukle(
  BuildContext context, {
  required Kiralama kira,
  required VideoAni an,
}) async {
  final devam = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      icon: const Icon(Icons.videocam_outlined),
      title: Text('${an.ad} videosu'),
      content: Text(
        '${_ipucu(an)}\n\n'
        '• Tek ve kesintisiz çekim yap (en fazla 3 dakika).\n'
        '• Kıyafeti önden, arkadan ve içten göster; etiketi, fermuarı, '
        'düğmeleri ve dikişleri yakın çek.\n'
        '• Gördüğün leke, sökük ya da kusuru ayrıca yakından göster.\n\n'
        'Video yüklendikten sonra değiştirilemez; hasar anlaşmazlığında '
        'kanıt olarak kullanılır.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Vazgeç'),
        ),
        FilledButton.icon(
          style: FilledButton.styleFrom(minimumSize: const Size(0, 44)),
          onPressed: () => Navigator.pop(context, true),
          icon: const Icon(Icons.fiber_manual_record, size: 18),
          label: const Text('Çekime başla'),
        ),
      ],
    ),
  );
  if (devam != true || !context.mounted) return null;

  // Galeriden eski bir video seçilememesi için yalnızca kamera.
  final XFile? dosya;
  try {
    dosya = await ImagePicker().pickVideo(
      source: ImageSource.camera,
      preferredCameraDevice: CameraDevice.rear,
      maxDuration: _enUzunCekim,
    );
  } catch (_) {
    if (context.mounted) mesajGoster(context, 'Kamera açılamadı.');
    return null;
  }
  if (dosya == null || !context.mounted) return null;

  final depo = DurumKapsami.of(context).depo;
  final oran = ValueNotifier<double?>(null);
  final gezgin = Navigator.of(context);
  showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (context) => PopScope(
      canPop: false,
      child: AlertDialog(
        title: const Text('Video yükleniyor'),
        content: ValueListenableBuilder(
          valueListenable: oran,
          builder: (context, o, _) => Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              LinearProgressIndicator(value: o),
              const SizedBox(height: 8),
              Text(o == null ? 'Hazırlanıyor…' : '%${(o * 100).round()}'),
            ],
          ),
        ),
      ),
    ),
  );
  try {
    return await depo.videoYukle(
      kira.id,
      an,
      dosya,
      ilerleme: (o) => oran.value = o,
    );
  } catch (e) {
    if (context.mounted) mesajGoster(context, hataMetni(e));
    return null;
  } finally {
    gezgin.pop();
    oran.dispose();
  }
}

/// Kiralamanın dört teslim anını, videosu çekilmiş olanları izlenebilir
/// biçimde gösterir.
class TeslimVideolari extends StatelessWidget {
  const TeslimVideolari(this.kira, {super.key});

  final Kiralama kira;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 6,
    runSpacing: 6,
    children: [
      for (final an in VideoAni.values)
        if (kira.videolar[an] case final kayit?)
          ActionChip(
            avatar: const Icon(Icons.play_circle_outline, size: 18),
            label: Text(an.ad),
            tooltip: '${an.aciklama} · ${_zamanBicim.format(kayit.zaman)}',
            onPressed: () => showDialog<void>(
              context: context,
              builder: (_) =>
                  _VideoOynatici(an, kayit, DurumKapsami.of(context).depo),
            ),
          )
        else if (_bekleniyor(an))
          Chip(
            avatar: const Icon(Icons.videocam_off_outlined, size: 18),
            label: Text(an.ad),
            labelStyle: const TextStyle(color: Colors.black45),
          ),
    ],
  );

  /// Kiralamanın geldiği aşamada çekilmiş olması gereken an mı?
  bool _bekleniyor(VideoAni an) =>
      switch (an) {
        VideoAni.gonderim => KiraDurumu.kargoda,
        VideoAni.teslimAlim => KiraDurumu.teslimEdildi,
        VideoAni.iadeGonderim => KiraDurumu.iadeBekleniyor,
        VideoAni.iadeAlim => KiraDurumu.tamamlandi,
      }.index <=
      kira.durum.index;
}

class _VideoOynatici extends StatefulWidget {
  const _VideoOynatici(this.an, this.kayit, this.depo);

  final VideoAni an;
  final VideoKaydi kayit;
  final Depo depo;

  @override
  State<_VideoOynatici> createState() => _VideoOynaticiDurumu();
}

class _VideoOynaticiDurumu extends State<_VideoOynatici> {
  VideoPlayerController? _oynatici;
  bool _hata = false;

  @override
  void initState() {
    super.initState();
    _ac();
  }

  Future<void> _ac() async {
    try {
      final adres = await widget.depo.videoAdresi(widget.kayit.yol);
      final o = VideoPlayerController.networkUrl(Uri.parse(adres));
      await o.initialize();
      if (!mounted) {
        await o.dispose();
        return;
      }
      setState(() => _oynatici = o..play());
    } catch (_) {
      if (mounted) setState(() => _hata = true);
    }
  }

  @override
  void dispose() {
    _oynatici?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final o = _oynatici;
    return AlertDialog(
      title: Text(widget.an.ad),
      contentPadding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      content: SizedBox(
        width: 480,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (_hata)
              const Padding(
                padding: EdgeInsets.all(24),
                child: Text('Video açılamadı.'),
              )
            else if (o == null)
              const Padding(
                padding: EdgeInsets.all(32),
                child: CircularProgressIndicator(),
              )
            else ...[
              ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.sizeOf(context).height * 0.6,
                ),
                child: AspectRatio(
                  aspectRatio: o.value.aspectRatio,
                  child: GestureDetector(
                    onTap: () => setState(
                      () => o.value.isPlaying ? o.pause() : o.play(),
                    ),
                    child: VideoPlayer(o),
                  ),
                ),
              ),
              VideoProgressIndicator(o, allowScrubbing: true),
            ],
            const SizedBox(height: 8),
            Text(
              '${widget.an.aciklama} · '
              '${_zamanBicim.format(widget.kayit.zaman)}',
              style: const TextStyle(color: Colors.black54, fontSize: 13),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Kapat'),
        ),
      ],
    );
  }
}
