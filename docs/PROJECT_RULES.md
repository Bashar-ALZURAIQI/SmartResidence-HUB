# D projesi kural kartı

| Kural | Resmî davranış | Phase 3 yaklaşımı |
|---|---|---|
| K3 | Yalnızca aktif birime tahakkuk ve tutar dönem tarifesinden | Site, yıl ve tür tarifesi. Eksik tarife açık hata |
| K4 | Pozitif ödeme, toplam ödenmemiş borcu aşamaz | Birim kilidinden sonra SQL borç kontrolü |
| K5 | En eski tam ödenmemiş tahakkuktan başlayarak tek transaction ile dağıtım | Dönem ve kimlik sırası. XACT_ABORT, TRY/CATCH, COMMIT ve ROLLBACK, THROW |
| K6 | Vadesi geçmiş tam ödenmemiş tahakkuka gün bazlı bedel | Ayarlardaki günlük tutar × vade sonrası gün sayısı |
| K7 | En az üç gecikmiş ve ödenmemiş tahakkukta uyarı kaydı | Açılışta, uygulama çalışırken düzenli ve yönetici ekranı açılırken yenileme |
| K8 | Sakin yalnızca güncel ilişkili birimine talep açabilir | Oturumdan aktarılan kullanıcı kimliği SQL'de rol ve güncel ilişkiyle doğrulanır |

## Tasarım varsayımları

- Para birimi TRY, iş tarihi İstanbul yerel tarihidir. Vade günü ücret sıfır. Tarife günü ay uzunluğunu aşarsa ay sonu. Kısmi ödenmiş ve pozitif bakiyeli gecikmiş tahakkuk K7 sayımına girer.
- Tahakkuklar en eskiden başlayarak ödenir. Aynı tahakkukta önce gecikme bedeli, sonra anapara. İkisi ayrı saklanır. Geçmiş ödeme ve kapanış değerleri korunur. Açık kayıtlar için güncel günlük tutar başlangıç varsayımıdır.
- Günlük tutar azalırsa brüt hesap geçmişte tahsil edilen bedelin altına düşebilir. Öneri açık gecikme borcunu sıfırda sınırlandırmak ve tarihsel tahsilatı saklamaktır. Otomatik iade veya alacak oluşturma ayrı politikadır. Alternatifler, oranı tahakkukta sabitlemek veya yürürlük tarihli oranlarla günleri bölmektir. Bunlar sırasıyla geçmişi öngörülebilir kılar veya değişiklikleri ileriye dönük uygular. Phase 3 öncesinde karar kaydedilir.
- Geriye dönük ödeme ilk sürümde reddedilir. Toplu tahakkukta eksik tarife tüm grubu engeller. Birim/dönem benzersizliği yapısal güvence olup K2 ek kart puanı getirmez.
- İkamet aralığında başlangıç ve bitiş dâhildir. Sonu boş ilişki sürer. Sakin güncel yetkili birimin güncel borcunu ve kendi ilişki dönemiyle sınırlı hareket ayrıntılarını görür. Önceki sakinlerin kişisel bilgileri sunulmaz. Eşzamanlı malik ve kiracı erişim kapsamı Phase 3 öncesinde gözden geçirilir.
- K7 yenilemesi uygulama yeniden başladığında kaçırılan vadeleri yakalar. Uygulama kapalıyken zamanında bildirim gerekirse Windows Task Scheduler değerlendirilir. Eşik altına inince uyarı kapatılır; yeni eşik aşımında yeniden açılabilir.
- K1, K2 ve K9–K12 kişisel puana dahil değildir. Durum geçmişi genel madde 4.4 gereğidir.
