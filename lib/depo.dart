import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';

import 'modeller.dart';

/// Firestore'a yapılan tüm yazmalar. Kiralama ile stok her zaman aynı
/// batch'te değişir; kurallar (firestore.rules) bu eşleşmeyi doğrular.
class Depo {
  Depo([FirebaseFirestore? db, FirebaseStorage? storage])
    : db = db ?? FirebaseFirestore.instance,
      _storage = storage;

  final FirebaseFirestore db;
  final FirebaseStorage? _storage;
  FirebaseStorage get storage => _storage ?? FirebaseStorage.instance;

  static const guvenceUcreti = 99;

  CollectionReference<Map<String, dynamic>> get kiyafetler =>
      db.collection('kiyafetler');
  CollectionReference<Map<String, dynamic>> get stoklar =>
      db.collection('stok');
  CollectionReference<Map<String, dynamic>> get kiralamalar =>
      db.collection('kiralamalar');
  DocumentReference<Map<String, dynamic>> kullanici(String uid) =>
      db.doc('kullanicilar/$uid');

  // ---------------- Müşteri ----------------

  Future<String> kirala(Kiralama k) async {
    final ref = kiralamalar.doc();
    final batch = db.batch()
      ..set(ref, {...k.yeniBelge(), 'olusturma': FieldValue.serverTimestamp()})
      ..update(stoklar.doc(k.kiyafetId), {
        // Beden "38" gibi rakamla başlayabildiği için FieldPath şart.
        FieldPath(['kirada', k.beden]): FieldValue.increment(1),
        'sonKiralama': ref.id,
      });
    await batch.commit();
    return ref.id;
  }

  /// Hazırlanma aşamasındaki kiralamayı siler ve parçayı stoğa geri koyar.
  Future<void> iptalEt(Kiralama k) async {
    final batch = db.batch()
      ..delete(kiralamalar.doc(k.id))
      ..update(stoklar.doc(k.kiyafetId), {
        FieldPath(['kirada', k.beden]): FieldValue.increment(-1),
        'sonKiralama': k.id,
      });
    await batch.commit();
  }

  /// Müşteri kutu açılış videosuyla teslim aldığını bildirir.
  Future<void> teslimAldim(Kiralama k, String yol, String uid) =>
      kiralamalar.doc(k.id).update({
        'durum': KiraDurumu.teslimEdildi.name,
        ..._videoAlani(VideoAni.teslimAlim, yol, uid),
      });

  /// Müşteri iade paketleme videosuyla kargoya verdiğini bildirir.
  Future<void> iadeKargosunaVerildi(Kiralama k, String yol, String uid) =>
      kiralamalar.doc(k.id).update({
        'durum': KiraDurumu.iadeBekleniyor.name,
        ..._videoAlani(VideoAni.iadeGonderim, yol, uid),
      });

  // ---------------- Teslim videoları ----------------

  /// Videoyu Storage'a yükler ve dosya yolunu döndürür. Kurallar gereği
  /// yüklenen dosya bir daha değiştirilemez ve silinemez.
  Future<String> videoYukle(
    String kiralamaId,
    VideoAni an,
    XFile dosya, {
    void Function(double oran)? ilerleme,
  }) async {
    final yol = an.dosyaYolu(kiralamaId, DateTime.now().millisecondsSinceEpoch);
    final ref = storage.ref(yol);
    final bilgi = SettableMetadata(contentType: dosya.mimeType ?? 'video/mp4');
    final gorev = kIsWeb
        ? ref.putData(await dosya.readAsBytes(), bilgi)
        : ref.putFile(File(dosya.path), bilgi);
    final dinleyici = gorev.snapshotEvents.listen((s) {
      if (s.totalBytes > 0) ilerleme?.call(s.bytesTransferred / s.totalBytes);
    });
    try {
      await gorev;
    } finally {
      await dinleyici.cancel();
    }
    return yol;
  }

  Future<String> videoAdresi(String yol) => storage.ref(yol).getDownloadURL();

  static Map<String, dynamic> _videoAlani(
    VideoAni an,
    String yol,
    String uid,
  ) => {
    'videolar.${an.name}': {
      'yol': yol,
      'uid': uid,
      'zaman': FieldValue.serverTimestamp(),
    },
  };

  // ---------------- Yönetici ----------------

  Future<void> durumAyarla(Kiralama k, KiraDurumu yeni) =>
      kiralamalar.doc(k.id).update({'durum': yeni.name});

  /// Satıcı videosunu (paketleme / iade açılışı) kiralamaya ekler. Kargoya
  /// verme ve iadeyi kapatma, ilgili video eklenmeden kurallarca reddedilir.
  Future<void> videoEkle(Kiralama k, VideoAni an, String yol, String uid) =>
      kiralamalar.doc(k.id).update(_videoAlani(an, yol, uid));

  /// İade depoya ulaştı. Hasarlıysa parça bakıma ayrılır (müsait stoğa
  /// dönmez), değilse hemen yeniden kiralanabilir.
  Future<void> iadeTeslimAl(Kiralama k, {required bool hasarli}) async {
    final b = k.beden;
    final batch = db.batch()
      ..update(kiralamalar.doc(k.id), {
        'durum': KiraDurumu.tamamlandi.name,
        'hasarli': hasarli,
        'iadeAlindi': FieldValue.serverTimestamp(),
      })
      ..update(stoklar.doc(k.kiyafetId), {
        FieldPath(['kirada', b]): FieldValue.increment(-1),
        if (hasarli) ...{
          FieldPath(['toplam', b]): FieldValue.increment(-1),
          FieldPath(['bakimda', b]): FieldValue.increment(1),
        },
      });
    await batch.commit();
  }

  Future<void> stokEkle(String kiyafetId, String beden, int fark) =>
      stoklar.doc(kiyafetId).update({
        FieldPath(['toplam', beden]): FieldValue.increment(fark),
      });

  Future<void> bakimdanDondu(String kiyafetId, String beden) =>
      stoklar.doc(kiyafetId).update({
        FieldPath(['bakimda', beden]): FieldValue.increment(-1),
        FieldPath(['toplam', beden]): FieldValue.increment(1),
      });
}
