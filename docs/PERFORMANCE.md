# Sentetik performans ölçümü

Phase 7 eşzamanlı HTTP ölçümü [ayrı yük kaydındadır](LOAD_TEST_RESULTS.md). Veri hacmi ölçümleriyle farklı senaryoları kapsar.

Yedekten dönen ayrı SQL Server kopyasında 50.000 denetim kaydı ve 15.000 arıza talebi eklendi. database/tests/test-phase6-volume.sql yalnızca SmartResidenceDB_Restore_ önekli ayrı kopyada çalışır. Yeni denetim prosedürünü uyguladıktan sonra sqlcmd ile çalıştırılabilir. Uygulamanın ana veritabanına sentetik yük eklenmez.

| Ölçüm | Sonuç |
|---|---|
| SQL pano sorgusu | 363 ms |
| SQL denetim ilk sayfa, yeniden eskiye | 643 ms |
| SQL denetim 2500. sayfa, eskiden yeniye | 519 ms |
| Edge pano, üç yükleme | 2.830, 2.691 ve 2.661 ms |
| Edge ilk yanıt, üç yükleme | 2.764, 2.634 ve 2.605 ms |
| 2.500 satır, 90 sayfa PDF | 760 ms, 377.392 bayt |
| 50.000 satır XLSX | 1.143 ms, 275.839 bayt |
| PDF ve XLSX ölçüm sürecinin tepe çalışma kümesi | 197.754.880 bayt |
| Edge PDF yükleme, 2.182.487 bayt | 3.254 ms |

Son SQL sayfasındaki 20 satır ve en eski sıralama Edge ile doğrulandı. Denetim sayfası izinli sıralamayı tüm filtreli veri kümesine SQL tarafında uygular. Ortak tablolardaki sütun düğmeleri görüntülenen sayfayı sıralar ve bunu düğme başlığında bildirir. Büyük PDF ve XLSX'in sayfa/satır sayıları ve toplamları üretilen dosyalardan okundu. Dosyanın yükleme ve indirme baytları eşleşti.

Bu değerler tek Windows makinesindeki yerel ölçümlerdir. Eşzamanlı ticari trafik, başka donanım veya WAN gecikmesi için kapasite garantisi vermez.
