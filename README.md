# Kocaeli Ulaşım Cüzdanı

Flutter ile çalışan yerel mobil prototip. Rillo görsel referansından geliştirilmiş Türkçe ulaşım kartı yönetimi.

## 1.1 güncellemesi

- Aktarım ve bakiye yükleme ayrı sayfalardır. Aktarım onay diyaloğundan, yükleme özet ve açık demo onayından sonra bakiyeyi değiştirir. Sonuçta yumuşak baskı animasyonlu işlem fişi açılır.
- Otobüs, Akçaray ve vapur örnek kayıtları; ana sayfa, geçmiş, hat detayı ve istatistikte aynı tür eşlemesiyle ikon gösterir.
- Kartlarda Kocaeli yazısı bulunur. Tam Kart Kentkart, diğer iki kart KOBİL altyapılı görsel konsepttir. KOBİL — Kocaeli Bilişim adı ve K işareti tasarım önerisidir; sağlayıcı bağlantısı yoktur.
- Dört kaydırılabilir kampanya: bisiklet aktarması, kültür etkinliği dönüş desteği, vapur aktarması ve ilk dijital yükleme. Fare/dokunma ile sürükleme, önceki/sonraki okları ve tıklanabilir sayfa noktaları desteklenir. Süre, sınır ve kullanım koşulları kampanya sayfalarında bulunur; gerçek hak tanımlanmaz.
- Yedek Kart, aynı bakiye ve kart yuvası korunarak Dijital Karta dönüştürülür. Devre çizgileri ve nokta desenli kaplama yalnızca bu kartta kullanılır. Mevcut kayıtlar ilk güncellemede Dijital Kartı varsayılan yapar; kullanıcı sonradan varsayılanı değiştirebilir.
- Profilde kişisel bilgiler formu, kart/hesap yönetimi, varsayılan kart seçimi, güvenlik/gizlilik, aramalı yardım ve hakkında/lisans sayfaları bulunur.
- Bildirim kategorileri, uyarı eşiği, sessiz saatler, bakiye gizleme ve hareketi azaltma tercihleri kalıcıdır. SMS/e-posta seçimleri yalnızca kaydedilen tercihlerdir; mesaj gönderilmez.
- Yalnızca açık sekme oluşturulur; grafik değişmeyen veride yeniden boyanmaz. Form kontrolcüleri sayfalarla birlikte kapatılır. Tutarlar kuruş olarak tutulur; yeni yükleme sınırı 1–2.000 TL'dir.

## Çalıştırma

flutter pub get
flutter run -d chrome

## Kontroller

flutter analyze
flutter test
flutter test tool/rillo_capture_test.dart
flutter build web --no-web-resources-cdn

## Davranışlar

- Profil: Halil Anık, kullanıcı tarafından verilen resim. Karşılama dilimleri: 00–05 Geceye merhaba, 05–11 Günaydın, 11–17 İyi günler, 17–21 İyi akşamlar, 21–24 İyi geceler. Cihazın yerel saati kullanılır, açık ekranda her dakika yenilenir.
- Anasayfa: hesap bakiyesi, hesap + kart toplamı, bakiye ekleme, aktarım, QR kartlar ve son hareketler. Para kuruş cinsinden saklanır ve TL olarak gösterilir.
- Diğer: QR Kartlar, Bakiye Aktarımı ve hesap/kart yönetimi için tasarlanmış alt menü.
- Bakiye aktarımı: hesap ve üç kart arasında yapılır; aynı kaynak/hedef, yetersiz bakiye ve dondurulmuş kartlar reddedilir. Aktarım toplam bakiyeyi değiştirmez.
- İstatistik: varsayılan Toplam (hesap + tüm kartlar), kaydırarak tek kart kapsamı. Haftalık / Aylık / Yıllık hem seçim düğmeleri hem üst menüyle değiştirilir. Biniş sayısı veya TL harcama grafiği, bugünkü binişler, hafta/ay harcamaları ve kullanım sırasına göre hat listesi aynı örnek kayıtlardan hesaplanır. Dönemler son 7 gün, son 30 gün ve son 12 aydır. Aylık hedef ulaşım bütçesidir; halka gösterge yoktur.
- Cüzdan: kart katmanlarına dokunarak veya yatay kaydırarak seçim; kart bilgileri, bakiye yükleme ve QR. Gereksiz işlem listesi kaldırılmıştır.
- Kart dondurma/açma: iki adım tamamlanmadan durum değişmez. Demo şifresi 123456, demo SMS kodu 654321. Gerçek SMS veya kimlik doğrulama servisi bulunmaz; bu üretim güvenliği değildir.
- QR: 60 saniyelik yerel demo kodları, kart seçimi, yenileme ve dondurulmuş kart durumları. Gerçek ulaşımda geçerli değildir.
- Profil alt sayfaları: kişisel bilgiler, güvenlik/gizlilik, bildirim tercihleri, yardım ve hakkında içerikleri.

Bakiyeler, kart durumları ve tercihler SharedPreferences içinde rillo.transport.v2 anahtarında saklanır. Önceki finans prototipinin verileri taşınmaz. Yolculuk kayıtları örnektir; resmî tarife/işlem verisi veya banka bağlantısı yoktur.

## Tasarım

Referans: https://www.behance.net/gallery/253003135/Rillo-Branding
Renkler: #122D00, #B5E000, #7BC6F2, #FADD56, bej ve beyaz. Kocaeli yazısı Manrope ile, KOBİL işareti vektör yollarıyla oluşturulmuştur. Referanstaki Hurme/Helvetica dosyaları mevcut değildir; açık lisanslı Manrope kullanılır. Lisans dosyaları assets altında bulunur.

Alt gezinme: Anasayfa, Bisiklet, ortada QR, Cüzdan ve Profil. Bisiklet sekmesinde KOBİS prototipi bulunur: OpenStreetMap haritası, gerçek koordinatlı seçilebilir istasyonlar, istasyon listesi ve detayı, demo QR tarama, manuel kod girişi, onaylı kiralama özeti, süre göstergeli demo sürüş, iade ve sürüş geçmişi. İstasyonlar https://danilis567.github.io/ruti-api/downloads/kobis_park_yerleri/bisiklet-park-yerleri.json kaynağından alınır (77 istasyon). Başlangıç Umuttepe yerleşkesidir; Konumumu kullan düğmesi cihaz konumunu izinle alır. Mesafeler kuş uçuşudur. Kaynak canlı bisiklet/boş park sayısı sağlamadığı için bunlar gösterilmez. Bağlantı kurulamazsa paketlenmiş JSON kopyasına dönülür. Gerçek kamera izni istenir ve mobile_scanner ile QR yerel olarak okunur. Herhangi bir QR, demo bisiklet 12135656 için kiralama özetini açar; QR içeriğindeki bağlantılar açılmaz. Elle 8 haneli kod (örnek 12135656) girilebilir. Gerçek kilit bağlantısı kullanılmaz. Demo sürüş bakiyeyi değiştirmez; birden fazla eşzamanlı sürüş ve dondurulmuş Dijital Kartla başlatma engellenir. Demo sürüş/geçmiş yalnızca mevcut oturumda saklanır.

İstatistik, Profil → Hesabım bölümünden ayrı bir sayfa olarak açılır. Ortadaki QR düğmesi seçili ulaşım kartının QR ekranını açar; KOBİS taraması Bisiklet sekmesindeki ayrı düğmeden açılır. Dondurulmuş kartın QR ekranında kod gösterilmez.




KOBİS haritası sağ üstteki tam ekran düğmesiyle büyütülür; geri dönülerek küçültülür. Haritanın konumu ve yakınlaştırması açılışta korunur. Kaynak atfı küçük bir © OpenStreetMap bağlantısı olarak gösterilir.

KOBİS tarama ekranı referansları: Pinterest araması https://tr.pinterest.com/search/pins/?q=bike%20rental%20qr%20scanner%20app%20ui (arama görselleri incelendi; pin ayrıntıları giriş istedi) ve https://grippbikes.com/products/ (QR unlock görseli). Düzen: tam ekran vizör, kısa yönlendirme, ayrı alt işlem paneli; Kocaeli koyu yeşil/lime paleti. Kamera gerçektir; kiralama ve kilit açma demo modundadır.

