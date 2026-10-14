# Fitçek

Özel günler için kıyafet kiralama uygulaması: **giy, parla, geri gönder.**
Flutter + Firebase (Auth, Firestore, Storage).

## Öne çıkanlar

- Etkinliğe göre katalog, beden bazında canlı stok, 4 / 8 günlük kiralama
- Üyelik planları (Mini, Gece, Sınırsız) ve güvence seçeneği
- **Zorunlu teslim videoları:** malın el değiştirdiği her anda (paketleme,
  kutu açılışı, iade paketleme, iade açılışı) video çekilir. Videolar
  sonradan değiştirilemez; hasar anlaşmazlığında kanıt olur.
- Yönetim paneli: gönderimler, iadeler, stok ve bakım
- Tüm iş kuralları sunucu tarafında `firestore.rules` ve `storage.rules`
  ile denetlenir.

## Yerelde çalıştırma

Şimdilik yalnızca Firebase emülatörüyle çalışır (proje: `demo-gardirop`).
Gerekenler: Flutter, Java, Python 3, Firebase CLI.

```bash
./baslat.sh   # emülatörler + örnek veri + Chrome
```

Örnek hesaplar `tool/ornek_veri.py` dosyasının başında yazılıdır.

## Testler

```bash
flutter analyze
flutter test
python tool/kural_testi.py   # emülatör açıkken; güvenlik kuralları
```
