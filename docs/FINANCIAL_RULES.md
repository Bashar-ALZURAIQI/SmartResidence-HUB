# Finansal kurallar ve tasarım kararları

Öğretim elemanının K3–K8 kuralları [akademik belgede](ACADEMIC_REQUIREMENTS.md) izlenir. Bu sayfadaki dağıtım, tarih ve muhasebe ayrıntıları ürün kararlarıdır.

- Tahakkuk, dönem tarifesinden tutarı ve vadeyi kopyalar. Tarihi tarife düzenlemeleri geçmiş tahakkukları değiştirmez. Ayın sonunu aşan vade günü ay sonuna sınırlandırılır.
- Ödeme ve dağıtım tek transaction içindedir. En eski dönem ve tahakkuk kimliği önce gelir. Her tahakkukta önce gecikme, sonra anapara ödenir. Başlık tutarı dağıtım toplamıyla eşit olmalıdır. Aynı işlem kimliğinin eşleşen tekrarında kayıt yeniden oluşturulmaz. Finansal hareketler değişmezdir.
- Tahakkuk, ödeme ve uyarı yenilemesi veritabanı düzeyinde aynı transaction sahipli `sp_getapplock` kilidini alır. İkinci ödeme, ilk işlem bittikten sonra güncel borcu hesaplar. Bu basit strateji farklı birimlerin finans yazımlarını da sıraya koyar. Kapsamı ileride daraltmadan önce kilit sırası ve eşzamanlılık yeniden sınanmalıdır.
- Günlük oran ve hareketler TRY, `decimal(19,2)` ve kuruş hassasiyetindedir. Tam gün ile iki ondalıklı oran çarpımı ek yuvarlama gerektirmez. Ara hesaplar geniş DECIMAL türü kullanır. SQL parametresi kuruşa dönüştürülür, gelecekte girişte ikiden fazla ondalık basamak doğrulanmalıdır.
- İş günü İstanbul UTC+3 farkıyla bir kez belirlenir. Vade günü ücret sıfır, sonraki gün ilk gecikme günüdür. Normal ödeme iş günüyle kaydedilir. Geçmiş tarih yalnızca kontrollü veritabanı sahibi işlemine açıktır ve sonraki tarihli ödeme varsa reddedilir.
- Açık tahakkuklarda ölçüm tarihine kadar gerçekleşen ödemeler ve güncel günlük oran kullanılır. Tam kapatılan kayıt kapanıştaki brüt bedeli `FinalLateFee` alanında korur. Güncel oranla geçmişe hesap yaklaşık bir geriye bakıştır. Yürürlük tarihli oranlar eklenirse günler oran aralıklarına bölünebilir.
- Oran düşerse açık gecikme borcu `max(brüt bedel - tahsil edilen gecikme, 0)` olur. Pozitif ters fark `LateFeeReviewAmount` olarak tahakkuk fonksiyonunda ve birim raporunda görülebilir. Tarihli tahsilat `PaymentAllocations` içinde değişmeden kalır. Fark borç, otomatik iade veya aktarım kaydı değildir. Borç sonradan kapanırsa kapanış bedeli ve değişmez tahsilat farkı yeniden hesaplanabilir. Açık kayıtta oran yeniden artarsa inceleme farkı güncel ölçüme göre değişebilir. Kalıcı oran geçmişi ayrı geliştirmedir.
- Ayar düzenleme arayüzü Phase 4 ve sonrasında tasarlanır. Bu aşamada varsayılan veritabanı sahibi ayar değiştirebilir. Canlı finans işlemleri ile çakışmaması için aynı finans kilidiyle değişiklik yapılmalı. Uygulama rolüne doğrudan tablo yazımı verilmez.

## Gizlilik ve dashboard

Sakin talebinde kullanıcı kimliği güvenilir sunucudan gelir. SQL etkin hesabı, site rolünü, etkin birimi ve geçerli ikamet aralığını denetler. Phase 4 sakin okuma prosedürleri ve arayüzü güncel borcu ve yalnızca ikamet aralığına giren hareket ayrıntılarını döndürmelidir. Önceki sakinlerin kişisel alanları sunulmaz.

Doluluk, etkin birimler içinde en az bir geçerli ilişki olan tekil birim oranıdır. Tahsilat oranının payı seçili tahakkuk grubuna ayrılan anapara, paydası grubun tahakkuk tutarıdır. Nakit gelir ödeme ayına göre Payments, gider gider tarihine göre Expenses üzerinden toplanır. Bakım performansı için açık/gecikmiş sayılar ve tarihçedeki kapanış süreleri kullanılır. Bu göstergeler arayüz planıdır.

Phase 6 Site ayarları ekranı günü kuruş doğrulamasıyla, mevcut finans kilidi altında günceller. K7 eşiğini değiştirmez. Kapanmış borç ve ödeme kayıtlarının bütünlüğü SQL regresyonunda karşılaştırıldı.
