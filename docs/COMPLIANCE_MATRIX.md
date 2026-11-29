# Akademik uyum matrisi

Phase 9 arşivdeki BAK, çalıştırılabilir uygulama, Word taslağı ve yerel Benioku doğrulandı. Diagram_0 SQL kataloğunda korundu, SSMS görsel incelemesi açık. Öğrenci inceleme sütunları değişmedi. [Teslim doğrulaması](PHASE_9_VERIFICATION.md).

Phase 7 temiz akademik kurulumda örnek veri denetimi geçti. Roles doğal olarak iki kayıt içerir ve öğretim elemanının örnek kayıt istisnası kararı beklenir. Diagram_0 akademik temel yedeğinden daha önce geri yüklenen kopyada ve asıl yerel veritabanında doğrulandı.

Son yerel Release başlatmasından sonra Diagram_0 ve üç gecikmiş aidat eşiği yeniden okundu. [Kapanış doğrulaması](PHASE_7_VERIFICATION.md) akademik kanıtları ve açık değerlendirme adımlarını kaydeder.

Durum sözlüğü: Not Started (başlamadı), In Progress (sürüyor), Implemented (uygulandı), Tested (test edildi), Verified (doğrulandı). Yalnızca gerçek kanıtla ilerler. İnceleme sütunu öğrenci incelemesini ve gerektiğinde öğretim elemanı gösterimini ifade eder.

| Madde | Gereksinim | Puan | Dosya | SQL nesnesi | Test veya kanıt | Uygulama | İnceleme |
|---|---|---:|---|---|---|---|---|
| 8 | ER diyagramı | 10 | database/diagrams/ER.md | 24 tablo, 33 FK | Şema, SSMS kaydı ve geri yükleme doğrulandı | Tested | Not Started |
| 9 | 5 Stored Procedure | 20 | database/procedures/ | Beş ana usp_ nesnesi | Çalıştır ve açıkla | Tested | Not Started |
| 10 | 4 Trigger | 16 | database/triggers/ | Tahakkuk, geçmiş, denetim, finansal koruma | Çok satırlı DML | Tested | Not Started |
| 11 | View | 2 | database/views/ | vw_MonthlyAccrualAndCollection | RPT-02 | Tested | Not Started |
| 12 | 3 Function | 6 | database/functions/ | fn_CalculateLateFee, fn_GetUnitOutstandingDebt, fn_GetOverdueDuesCount | Tarih ve bakiye sınırı | Tested | Not Started |
| 13.4 | K3 | 3 | database/tests/ | usp_GenerateMonthlyDues | DB-K3 | Tested | Not Started |
| 13.4 | K4 | 3 | database/tests/ | usp_RecordPaymentAndAllocate | DB-K4 | Tested | Not Started |
| 13.4 | K5 | 3 | database/tests/ | Payments, PaymentAllocations | DB-K5 | Tested | Not Started |
| 13.4 | K6 | 3 | database/tests/ | fn_CalculateLateFee, Settings | DB-K6 | Tested | Not Started |
| 13.4 | K7 | 3 | database/tests/ | usp_RefreshOverdueAlerts, Alerts | DB-K7 | Tested | Not Started |
| 13.4 | K8 | 3 | database/tests/ | usp_CreateMaintenanceRequest, UnitResidents | DB-K8 | Tested | Not Started |
| 4.4, 13 | Yedi çalışan ekran | 7 | src/SmartResidence.Web/Pages/ | [Ekran–SQL eşlemesi](SCREEN_DATABASE_MAPPING.md) | HTTP ekran, rapor ve güvenlik testleri | Tested | Not Started |
| 14 | Canlı değişiklik | 15 | docs/PRESENTATION_GUIDE.md | Öğretim elemanının seçtiği nesne | 10 dakika, kabul ve ret | Not Started | Not Started |
| 20 | Word raporu | 3 | submission-local/ ve docs/PRESENTATION_GUIDE.md | Gerçek SQL nesneleri | Şema ve çalıştırma ile karşılaştır | In Progress | Not Started |
| 19 | Benioku.txt | 1 | Benioku.txt taslağı ve submission-local/ | Gerçek örnek ve deneme hesapları | Temiz ortam | In Progress | Not Started |
| 18 | Kod açıklamaları | 2 | src/ ve database/ | Türkçe DDL ve sonraki SQL nesneleri | Öğrenci incelemesi | In Progress | Not Started |
| 1–3, 5–7, 15–17 | Teslim, özgünlük ve sunum | — | submission-local/ | Geri yüklenebilir veritabanı | OPS-01/02, DBS paketi | In Progress | Not Started |
| 4 | Örnek veriler | — | database/seed/ | Tanım ve işlem tabloları | 10/30 sayımı ve ilişkiler | Tested | Not Started |
| **21** | **Toplam** | **100** | — | — | — | — | — |

Phase 2'de fiziksel şema, kısıt ve indeks testi çalıştırıldı. Şema testi K3–K8, uygulama veya sunum puanlarını doğrulamaz. [Değerlendirme koşulları](ACADEMIC_REQUIREMENTS.md#değerlendirmeyi-doğrudan-etkileyen-koşullar) toplam puanın üzerinde uygulanır.

Phase 3 SQL testleri ve yedekten geri yükleme tamamlandı. ER incelemesi, öğretim elemanı sunumu ve değerlendirmesi ayrıdır. [Kanıt](PHASE_3_VERIFICATION.md).

Phase 4 web ekranları test ortamında doğrulandı. Öğretim elemanının puanlaması, bireysel canlı düzenleme, Word raporu ve nihai teslim paketi ayrı değerlendirilir. [HTTP ve SQL doğrulama kaydı](PHASE_4_VERIFICATION.md).

Phase 5 için 100 puanlık yapı korunur. Zorunlu ekranlar ve kurallar yeniden sınanır. [Phase 5 doğrulaması](PHASE_5_VERIFICATION.md).

Phase 6 ticari modülleri 100 puanlık akademik kapsamı değiştirmez. v0.5.0-academic-baseline etiketi akademik çekirdek referansıdır. Zorunlu ekran ve raporlar ile K3–K8 sonuçları [Phase 6 doğrulamasında](PHASE_6_VERIFICATION.md) izlenir. [Ticari ilişki uzantısı](../database/diagrams/PHASE_6_ER.md) akademik ER'den ayrı tutulur.
