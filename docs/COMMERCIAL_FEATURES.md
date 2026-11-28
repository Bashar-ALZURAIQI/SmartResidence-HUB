# Sözleşme yönetimi

Yetkili yönetici, Operasyon menüsünde Sözleşmeler ekranını açar. Sakin ve bağımsız bölüm, mevcut ikamet ilişkisinden seçilir. Tür, tarih aralığı, durum ve açıklama kaydedilebilir. Belgeler ekranında önceden yüklenmiş sözleşme türündeki PDF, aynı site ve uygun bölüm kapsamında ilişkilendirilebilir.

Sözleşme, ikamet yetkisi veya aidat kaydı oluşturmaz, değiştirmez ve iptal etmez. Kira tahsilatı, depozito, elektronik imza ve otomatik silme uygulanmaz. Sonlandırma durum değişikliğidir. Bağımsız bölüm veya taraf ilişkisi ayrı yetkili süreçten yönetilir.

Etkin sözleşmelerin bitişine 30 gün kaldığında yönetici listesi uyarı gösterir. Bitiş tarihi geçince süresi doldu uyarısı görünür. Uyarı geçerli kayıttan hesaplanır, sayfa yenilemesi bildirim satırı üretmez. Bu uyarılar yönetici listesindedir. Bildirim merkezi ve okundu durumu ayrı aşamadır.

Her değişiklik AuditLogs üzerinde kullanıcı ve durum/tarih özeti bırakır. Açıklama metni denetim kaydına kopyalanmaz. Eşzamanlı değişen sözleşmenin eski sürümü kaydedilemez.

## Personel ve iş yükü

Personel sayfası mevcut Staff kaydına uzmanlık alanı ekler. Personel için ayrı oturum veya rol oluşturulmaz. Pasif personel yeni göreve atanamaz. Mevcut görevler listelenmeye devam eder ve gerektiğinde bakım ekranından yeniden atanır.

Açık, geciken ve kapanmış adetler güncel atamadan gelir. Ortalama süre, güncel atamalı kapanmış kayıtlarda açılış ile son kapanış olayı arasındaki farktır. Kapanış olayı olmayan kayıtlarda süre uydurulmaz. Bu ölçüm, geçmiş atama değişiklikleri bilinmediğinde bireysel performans kanıtı olarak kullanılmaz.

## Bildirim merkezi

Bildirim merkezi, geciken aidat K7 uyarılarını, geciken bakım taleplerini, durum değişikliklerini, ilgili sözleşme bitişlerini ve duyuruları SQL kaynaklarından okur. Yönetici site kapsamını, sakin etkin ikamet ve kendi talep kapsamını kullanır. Sözleşme uyarısı ilgili sakine ve yetkili yöneticiye gösterilir.

Kullanıcı bildirimin ayrıntısında okundu durumunu kaydedebilir veya listede yalnızca okunmamış bildirimleri filtreleyebilir. İçerik kopyalanmadığı ve kullanıcı, site, tür, kaynak, oluşum anahtarı tekil olduğu için tekrar çalıştırma çoğaltmaz. E-posta ve SMS gönderilmez.

## Hesap yönetimi

Site yöneticisi kendi sitesine özel sakin hesabı ekler, sakin ilişkisini seçer, adı ve durumu günceller ve parolayı yerel olarak sıfırlar. Kapsam, başka siteye veya yönetici rolüne bağlı hesapları içermez. Yeni hesap yalnızca Resident rolü alır. Yönetici terfisi bu web ekranından yapılmaz.

Giriş ve parola değiştirme mevcut ASP.NET Core PasswordHasher altyapısını kullanır. Parolalar veya karmalar ekrana ve işlem geçmişine yazılmaz. Kullanıcı kendi parolasını değiştirirken eski parolayı doğrular. Kimlik, durum veya parola değiştiğinde oturum sürümü yenilenir ve eski çerezler sonraki istekte reddedilir.

## Site ayarları

Site yöneticisi adı, günlük gecikme bedelini, 1–10 MB yükleme sınırını ve bakım bildirimlerinin görünürlüğünü düzenler. Arıza fotoğrafı ayrıca 5 MB üst sınırına tabidir. K7 eşiği salt okunur. Ücret değişikliği ortak finans kilidiyle uygulanır. Kapanmış kayıtlar ve geçmiş ödeme dağıtımları değişmez. Açık borç mevcut finans kararına göre güncel oranla hesaplanır.

## İşlem geçmişi

İşlem geçmişi ekranı yöneticiye kendi sitedeki işlem zamanı, kullanıcı, tür ve kayıt kimliğini gösterir. Tarih, kayıt türü ve kullanıcı, işlem kodu veya kimlik araması sunucu tarafında uygulanır. Liste 20 satırla sayfalanır. Serbest denetim metni yerine yalnızca sistem tarafından oluşturulan sözleşme ve ayar özetleri gösterilir.
