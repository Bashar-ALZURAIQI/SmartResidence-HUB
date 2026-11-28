# Veri sözlüğü

Phase 7 temiz akademik örnek veri sorgusunda Roles 2, Settings 10, Users 60 ve UserRoles 60 satır içerdi. Kayıt sayısı denetimi tanım ve işlem tabloları için geçti. Doğal iki rolün sayısı değerlendirmede öğretim elemanına sorulmalıdır. Ticari örnek kayıt sayısı ayrı sınanır.

FK ilişkilerinde silme davranışı NO ACTION'dır. PK ve UNIQUE kısıtlarının destek indeksleri SQL Server tarafından oluşturulur.

## Sites

Site. Akademik kapsam: Madde 4.4.

| Sütun | SQL türü | NULL | Varsayılan |
|---|---|---|---|
| SiteId | `int` | Hayır | IDENTITY(1,1) |
| Code | `nvarchar(24)` | Hayır | — |
| Name | `nvarchar(160)` | Hayır | — |
| IsActive | `bit` | Hayır | `1` |

- PK (SiteId)
- `UNIQUE (Code)`

## Blocks

Blok. Akademik kapsam: Madde 4.4.

| Sütun | SQL türü | NULL | Varsayılan |
|---|---|---|---|
| BlockId | `int` | Hayır | IDENTITY(1,1) |
| SiteId | `int` | Hayır | — |
| Name | `nvarchar(80)` | Hayır | — |
| IsActive | `bit` | Hayır | `1` |

- PK (BlockId)
- `FOREIGN KEY (SiteId) REFERENCES dbo.Sites (SiteId)`
- `UNIQUE (SiteId,Name)`
- `UNIQUE (SiteId,BlockId)`

## UnitTypes

Bölüm türü. Akademik kapsam: Madde 4.4.

| Sütun | SQL türü | NULL | Varsayılan |
|---|---|---|---|
| UnitTypeId | `int` | Hayır | IDENTITY(1,1) |
| Name | `nvarchar(80)` | Hayır | — |

- PK (UnitTypeId)
- `UNIQUE (Name)`

## Units

Bağımsız bölüm. Akademik kapsam: Madde 4.4.

| Sütun | SQL türü | NULL | Varsayılan |
|---|---|---|---|
| UnitId | `int` | Hayır | IDENTITY(1,1) |
| SiteId | `int` | Hayır | — |
| BlockId | `int` | Hayır | — |
| UnitTypeId | `int` | Hayır | — |
| UnitNumber | `nvarchar(24)` | Hayır | — |
| Floor | `smallint` | Hayır | — |
| GrossArea | `decimal(9,2)` | Hayır | — |
| IsActive | `bit` | Hayır | `1` |

- PK (UnitId)
- `FOREIGN KEY (SiteId,BlockId) REFERENCES dbo.Blocks (SiteId,BlockId)`
- `FOREIGN KEY (UnitTypeId) REFERENCES dbo.UnitTypes (UnitTypeId)`
- `UNIQUE (BlockId,UnitNumber)`
- `UNIQUE (SiteId,UnitId)`
- `CHECK (GrossArea > 0)`
- İndeks (SiteId,UnitTypeId,IsActive)

## Residents

Sakin iletişimi. Akademik kapsam: Madde 4.4 ve K8.

| Sütun | SQL türü | NULL | Varsayılan |
|---|---|---|---|
| ResidentId | `int` | Hayır | IDENTITY(1,1) |
| FullName | `nvarchar(160)` | Hayır | — |
| Phone | `nvarchar(32)` | Evet | — |
| Email | `nvarchar(254)` | Evet | — |

- PK (ResidentId)

## UnitResidents

İkamet ve malik/kiracı geçmişi. Akademik kapsam: Madde 4.4 ve K8.

| Sütun | SQL türü | NULL | Varsayılan |
|---|---|---|---|
| UnitResidentId | `int` | Hayır | IDENTITY(1,1) |
| UnitId | `int` | Hayır | — |
| ResidentId | `int` | Hayır | — |
| RelationshipType | `varchar(6)` | Hayır | — |
| StartDate | `date` | Hayır | — |
| EndDate | `date` | Evet | — |

- PK (UnitResidentId)
- `FOREIGN KEY (UnitId) REFERENCES dbo.Units (UnitId)`
- `FOREIGN KEY (ResidentId) REFERENCES dbo.Residents (ResidentId)`
- `UNIQUE (UnitId,ResidentId,RelationshipType,StartDate)`
- `CHECK (RelationshipType IN ('Owner','Tenant'))`
- `CHECK (EndDate >= StartDate)`
- İndeks (ResidentId,StartDate,EndDate,UnitId)

## Users

Hesap ve parola karması. Akademik kapsam: Madde 4.4 ve K8.

| Sütun | SQL türü | NULL | Varsayılan |
|---|---|---|---|
| UserId | `int` | Hayır | IDENTITY(1,1) |
| ResidentId | `int` | Evet | — |
| Username | `nvarchar(100)` | Hayır | — |
| PasswordHash | `nvarchar(512)` | Hayır | — |
| IsActive | `bit` | Hayır | `1` |

- PK (UserId)
- `FOREIGN KEY (ResidentId) REFERENCES dbo.Residents (ResidentId)`
- `UNIQUE (Username)`
- İndeks (ResidentId)

## Roles

Rol tanımı. Akademik kapsam: Madde 4.4 ve K8.

| Sütun | SQL türü | NULL | Varsayılan |
|---|---|---|---|
| RoleId | `int` | Hayır | IDENTITY(1,1) |
| Code | `varchar(32)` | Hayır | — |

- PK (RoleId)
- `UNIQUE (Code)`

## UserRoles

Site bazında rol. Akademik kapsam: Madde 4.4 ve K8.

| Sütun | SQL türü | NULL | Varsayılan |
|---|---|---|---|
| UserId | `int` | Hayır | — |
| SiteId | `int` | Hayır | — |
| RoleId | `int` | Hayır | — |

- PK (UserId,SiteId,RoleId)
- `FOREIGN KEY (UserId) REFERENCES dbo.Users (UserId)`
- `FOREIGN KEY (SiteId) REFERENCES dbo.Sites (SiteId)`
- `FOREIGN KEY (RoleId) REFERENCES dbo.Roles (RoleId)`
- İndeks (SiteId,RoleId,UserId)

## DuesTariffs

Yıllık aidat tarifesi. Akademik kapsam: Madde 4.4 ve K3–K6.

| Sütun | SQL türü | NULL | Varsayılan |
|---|---|---|---|
| TariffId | `int` | Hayır | IDENTITY(1,1) |
| SiteId | `int` | Hayır | — |
| UnitTypeId | `int` | Hayır | — |
| TariffYear | `smallint` | Hayır | — |
| MonthlyAmount | `decimal(19,2)` | Hayır | — |
| DueDay | `tinyint` | Hayır | — |

- PK (TariffId)
- `FOREIGN KEY (SiteId) REFERENCES dbo.Sites (SiteId)`
- `FOREIGN KEY (UnitTypeId) REFERENCES dbo.UnitTypes (UnitTypeId)`
- `UNIQUE (SiteId,UnitTypeId,TariffYear)`
- `UNIQUE (SiteId,TariffId)`
- `CHECK (MonthlyAmount > 0 AND DueDay BETWEEN 1 AND 31 AND TariffYear BETWEEN 1900 AND 9999)`

## DuesAccruals

Aidat ve kapanış kaydı. Akademik kapsam: Madde 4.4 ve K3–K6.

| Sütun | SQL türü | NULL | Varsayılan |
|---|---|---|---|
| AccrualId | `int` | Hayır | IDENTITY(1,1) |
| SiteId | `int` | Hayır | — |
| UnitId | `int` | Hayır | — |
| TariffId | `int` | Hayır | — |
| BillingPeriod | `date` | Hayır | — |
| AccruedAmount | `decimal(19,2)` | Hayır | — |
| DueDate | `date` | Hayır | — |
| ClosedOn | `date` | Evet | — |
| FinalLateFee | `decimal(19,2)` | Evet | — |

- PK (AccrualId)
- `FOREIGN KEY (SiteId,UnitId) REFERENCES dbo.Units (SiteId,UnitId)`
- `FOREIGN KEY (SiteId,TariffId) REFERENCES dbo.DuesTariffs (SiteId,TariffId)`
- `UNIQUE (UnitId,BillingPeriod)`
- `UNIQUE (UnitId,AccrualId)`
- `CHECK (AccruedAmount > 0 AND DAY(BillingPeriod) = 1 AND DueDate >= BillingPeriod)`
- `CHECK ((ClosedOn IS NULL AND FinalLateFee IS NULL) OR (ClosedOn IS NOT NULL AND FinalLateFee IS NOT NULL AND FinalLateFee >= 0 AND ClosedOn >= BillingPeriod))`
- İndeks (UnitId,DueDate)

## Payments

Ödeme ve işlem anahtarı. Akademik kapsam: Madde 4.4 ve K3–K6.

| Sütun | SQL türü | NULL | Varsayılan |
|---|---|---|---|
| PaymentId | `int` | Hayır | IDENTITY(1,1) |
| UnitId | `int` | Hayır | — |
| RecordedByUserId | `int` | Hayır | — |
| PaymentDate | `date` | Hayır | — |
| Amount | `decimal(19,2)` | Hayır | — |
| PaymentMethod | `varchar(24)` | Hayır | — |
| OperationId | `uniqueidentifier` | Hayır | — |

- PK (PaymentId)
- `FOREIGN KEY (UnitId) REFERENCES dbo.Units (UnitId)`
- `FOREIGN KEY (RecordedByUserId) REFERENCES dbo.Users (UserId)`
- `UNIQUE (UnitId,PaymentId)`
- `UNIQUE (OperationId)`
- `CHECK (Amount > 0)`
- İndeks (UnitId,PaymentDate)

## PaymentAllocations

Anapara ve gecikme dağılımı. Akademik kapsam: Madde 4.4 ve K3–K6.

| Sütun | SQL türü | NULL | Varsayılan |
|---|---|---|---|
| PaymentId | `int` | Hayır | — |
| AccrualId | `int` | Hayır | — |
| UnitId | `int` | Hayır | — |
| PrincipalAmount | `decimal(19,2)` | Hayır | `0` |
| LateFeeAmount | `decimal(19,2)` | Hayır | `0` |

- PK (PaymentId,AccrualId)
- `FOREIGN KEY (UnitId,PaymentId) REFERENCES dbo.Payments (UnitId,PaymentId)`
- `FOREIGN KEY (UnitId,AccrualId) REFERENCES dbo.DuesAccruals (UnitId,AccrualId)`
- `CHECK (PrincipalAmount >= 0 AND LateFeeAmount >= 0 AND (PrincipalAmount > 0 OR LateFeeAmount > 0))`
- İndeks (AccrualId,PaymentId)

## ExpenseTypes

Gider tipi. Akademik kapsam: Madde 4.4.

| Sütun | SQL türü | NULL | Varsayılan |
|---|---|---|---|
| ExpenseTypeId | `int` | Hayır | IDENTITY(1,1) |
| Name | `nvarchar(100)` | Hayır | — |

- PK (ExpenseTypeId)
- `UNIQUE (Name)`

## Accounts

Site ödeme hesabı. Akademik kapsam: Madde 4.4.

| Sütun | SQL türü | NULL | Varsayılan |
|---|---|---|---|
| AccountId | `int` | Hayır | IDENTITY(1,1) |
| SiteId | `int` | Hayır | — |
| Name | `nvarchar(100)` | Hayır | — |
| IsActive | `bit` | Hayır | `1` |

- PK (AccountId)
- `FOREIGN KEY (SiteId) REFERENCES dbo.Sites (SiteId)`
- `UNIQUE (SiteId,Name)`

## Expenses

Gider ve belge. Akademik kapsam: Madde 4.4.

| Sütun | SQL türü | NULL | Varsayılan |
|---|---|---|---|
| ExpenseId | `int` | Hayır | IDENTITY(1,1) |
| AccountId | `int` | Hayır | — |
| ExpenseTypeId | `int` | Hayır | — |
| ExpenseDate | `date` | Hayır | — |
| Description | `nvarchar(1000)` | Hayır | — |
| Amount | `decimal(19,2)` | Hayır | — |
| DocumentNumber | `nvarchar(80)` | Hayır | — |

- PK (ExpenseId)
- `FOREIGN KEY (AccountId) REFERENCES dbo.Accounts (AccountId)`
- `FOREIGN KEY (ExpenseTypeId) REFERENCES dbo.ExpenseTypes (ExpenseTypeId)`
- `CHECK (Amount > 0)`
- İndeks (AccountId,ExpenseDate)
- İndeks (ExpenseTypeId,ExpenseDate)

## MaintenanceCategories

Arıza kategorisi. Akademik kapsam: Madde 4.4.

| Sütun | SQL türü | NULL | Varsayılan |
|---|---|---|---|
| CategoryId | `int` | Hayır | IDENTITY(1,1) |
| Name | `nvarchar(100)` | Hayır | — |

- PK (CategoryId)
- `UNIQUE (Name)`

## Staff

Bakım görevlisi. Akademik kapsam: Madde 4.4.

| Sütun | SQL türü | NULL | Varsayılan |
|---|---|---|---|
| StaffId | `int` | Hayır | IDENTITY(1,1) |
| SiteId | `int` | Hayır | — |
| FullName | `nvarchar(160)` | Hayır | — |
| IsActive | `bit` | Hayır | `1` |

- PK (StaffId)
- `FOREIGN KEY (SiteId) REFERENCES dbo.Sites (SiteId)`
- `UNIQUE (SiteId,StaffId)`

## MaintenanceRequests

Bakım talebi. Akademik kapsam: Madde 4.4 ve K8.

| Sütun | SQL türü | NULL | Varsayılan |
|---|---|---|---|
| RequestId | `int` | Hayır | IDENTITY(1,1) |
| SiteId | `int` | Hayır | — |
| UnitId | `int` | Hayır | — |
| CategoryId | `int` | Hayır | — |
| CreatedByUserId | `int` | Hayır | — |
| AssignedStaffId | `int` | Evet | — |
| Description | `nvarchar(2000)` | Hayır | — |
| Priority | `varchar(10)` | Hayır | `'Normal'` |
| Status | `varchar(16)` | Hayır | `'Open'` |
| OpenedAt | `datetime2(0)` | Hayır | `SYSUTCDATETIME()` |
| TargetDate | `date` | Hayır | — |
| ResolutionNote | `nvarchar(2000)` | Evet | — |

- PK (RequestId)
- `FOREIGN KEY (SiteId,UnitId) REFERENCES dbo.Units (SiteId,UnitId)`
- `FOREIGN KEY (CategoryId) REFERENCES dbo.MaintenanceCategories (CategoryId)`
- `FOREIGN KEY (CreatedByUserId) REFERENCES dbo.Users (UserId)`
- `FOREIGN KEY (SiteId,AssignedStaffId) REFERENCES dbo.Staff (SiteId,StaffId)`
- `CHECK (Priority IN ('Low','Normal','High','Urgent'))`
- `CHECK (Status IN ('Open','InProgress','Closed','Cancelled'))`
- İndeks (SiteId,Status,TargetDate)
- İndeks (UnitId,OpenedAt)

## MaintenanceStatusHistory

Durum geçmişi. Akademik kapsam: Madde 4.4.

| Sütun | SQL türü | NULL | Varsayılan |
|---|---|---|---|
| HistoryId | `int` | Hayır | IDENTITY(1,1) |
| RequestId | `int` | Hayır | — |
| ChangedByUserId | `int` | Hayır | — |
| PreviousStatus | `varchar(16)` | Hayır | — |
| NewStatus | `varchar(16)` | Hayır | — |
| ChangedAt | `datetime2(0)` | Hayır | `SYSUTCDATETIME()` |
| Description | `nvarchar(1000)` | Evet | — |

- PK (HistoryId)
- `FOREIGN KEY (RequestId) REFERENCES dbo.MaintenanceRequests (RequestId)`
- `FOREIGN KEY (ChangedByUserId) REFERENCES dbo.Users (UserId)`
- `CHECK (PreviousStatus <> NewStatus AND PreviousStatus IN ('Open','InProgress','Closed','Cancelled') AND NewStatus IN ('Open','InProgress','Closed','Cancelled'))`
- İndeks (RequestId,ChangedAt)

## Settings

Gecikme ve uyarı ayarları. Akademik kapsam: Madde 4.4 ve K6–K7.

| Sütun | SQL türü | NULL | Varsayılan |
|---|---|---|---|
| SiteId | `int` | Hayır | — |
| DailyLateFee | `decimal(19,2)` | Hayır | — |
| OverdueAlertThreshold | `int` | Hayır | `3` |

- PK (SiteId)
- `FOREIGN KEY (SiteId) REFERENCES dbo.Sites (SiteId)`
- `CHECK (DailyLateFee >= 0 AND OverdueAlertThreshold > 0)`

## Announcements

Duyuru. Akademik kapsam: Madde 4.4.

| Sütun | SQL türü | NULL | Varsayılan |
|---|---|---|---|
| AnnouncementId | `int` | Hayır | IDENTITY(1,1) |
| SiteId | `int` | Hayır | — |
| UnitId | `int` | Evet | — |
| Title | `nvarchar(180)` | Hayır | — |
| Body | `nvarchar(4000)` | Hayır | — |
| PublishedAt | `datetime2(0)` | Hayır | `SYSUTCDATETIME()` |

- PK (AnnouncementId)
- `FOREIGN KEY (SiteId) REFERENCES dbo.Sites (SiteId)`
- `FOREIGN KEY (SiteId,UnitId) REFERENCES dbo.Units (SiteId,UnitId)`
- İndeks (SiteId,PublishedAt)

## Alerts

Bölüm uyarısı. Akademik kapsam: Madde 4.4 ve K7.

| Sütun | SQL türü | NULL | Varsayılan |
|---|---|---|---|
| AlertId | `int` | Hayır | IDENTITY(1,1) |
| UnitId | `int` | Hayır | — |
| AlertType | `varchar(32)` | Hayır | — |
| OpenedAt | `datetime2(0)` | Hayır | `SYSUTCDATETIME()` |
| ClosedAt | `datetime2(0)` | Evet | — |
| Description | `nvarchar(1000)` | Hayır | — |

- PK (AlertId)
- `FOREIGN KEY (UnitId) REFERENCES dbo.Units (UnitId)`
- `CHECK (ClosedAt >= OpenedAt)`
- İndeks (UnitId,AlertType) benzersiz, ClosedAt IS NULL

## AuditLogs

Denetim kaydı. Akademik kapsam: Madde 4.4.

| Sütun | SQL türü | NULL | Varsayılan |
|---|---|---|---|
| AuditLogId | `int` | Hayır | IDENTITY(1,1) |
| SiteId | `int` | Hayır | — |
| ActorUserId | `int` | Evet | — |
| EntityType | `varchar(50)` | Hayır | — |
| EntityId | `int` | Hayır | — |
| ActionCode | `varchar(32)` | Hayır | — |
| OccurredAt | `datetime2(0)` | Hayır | `SYSUTCDATETIME()` |
| Description | `nvarchar(1000)` | Evet | — |

- PK (AuditLogId)
- `FOREIGN KEY (SiteId) REFERENCES dbo.Sites (SiteId)`
- `FOREIGN KEY (ActorUserId) REFERENCES dbo.Users (UserId)`
- İndeks (SiteId,OccurredAt)

## Phase 3 kullanımı

Fiziksel sütun ve anahtarlar değişmedi. ClosedOn ve FinalLateFee ödeme transaction'ında sabitlenir. PaidLateFee, PrincipalDue, LateFeeDue ve LateFeeReviewAmount fiziksel sütunlar değildir; fn_GetAccrualBalances tarafından hesaplanır. Alerts yaşam döngüsü açık satırı tekilleştiren mevcut filtreli indeksi kullanır.

## Phase 6 makbuzları

Makbuz ayrı satır olarak tutulmaz. SRH öneki ve Payments.PaymentId ile türetilir. Tutar ve dağıtım Payments ve PaymentAllocations kayıtlarından gelir. Başlıkta site ve bölümün güncel etiketleri yer alır. Makbuz okuması finansal kayıt oluşturmaz veya güncellemez.

## Phase 6 belge metadata kaydı

Documents, SiteId, isteğe bağlı UnitId ve UploadedByUserId yabancı anahtarlarını taşır. DocumentType izin verilen altı türden biridir. OriginalName kullanıcıya gösterilen dosya adıdır. StorageKey benzersiz rastgele anahtardır. ByteLength ve Sha256 indirme bütünlüğünü doğrular. UploadedAt UTC zamanıdır. ArchivedAt dolu olduğunda dosya web üzerinden indirilmez.

## Phase 6 sözleşmeleri

Contracts, site ve UnitResidents üzerinden bağımsız bölüm ile tarafı tanımlar. İsteğe bağlı DocumentId sözleşme PDF kaydına bağlanır. Başlangıç ve bitiş tarihleri sıralıdır. Tür ve durum kısıtlı değerlerdir. Revision eşzamanlı güncellemeleri ayıran rowversion alanıdır. Yetki ve ilişkili site doğrulaması SQL prosedüründedir. Akademik ikamet ilişkisi değişmez.

## Phase 6 arıza fotoğrafları

MaintenanceAttachments, RequestId üzerinden MaintenanceRequests ve UploadedByUserId üzerinden Users ile ilişkilidir. AttachmentId birincil anahtar ve StorageKey dosyanın benzersiz adıdır. ByteLength, Sha256 ve UploadedAt bütünlük ve tarih bilgisidir. Site kapsamı talep kaydından gelir. Dosya biçimi yeniden kodlanmış PNG'dir.

Staff.Specialization, ticari aşamada eklenen isteğe bağlı nvarchar(120) uzmanlık alanıdır. Kimlik doğrulama ilişkisi eklenmez.

NotificationReadStates, UserId ve SiteId yabancı anahtarları ile Kind, SourceId ve Occurrence anahtarlarını içerir. ReadAt UTC zamanıdır. Kaynak kimliği türle birlikte yorumlanır. İçerik Alerts, MaintenanceRequests, MaintenanceStatusHistory, Contracts veya Announcements kayıtlarından okunur.

Users.SecurityStamp, hesap kimliği, parola veya etkinlik değişikliğinde yenilenen oturum sürümüdür. Users, Roles ve UserRoles hesap ve yetki bağlarını korur.

Settings.UploadLimitMb site yükleme tavanıdır. Settings.MaintenanceNotices merkezdeki bakım durum ve gecikme bildirimlerinin görünürlüğünü belirler. K7 uyarıları bu seçenekten etkilenmez.

Son SQL Server katalog karşılaştırması ve sayım yöntemi [veritabanı tasarımında](DATABASE_DESIGN.md) bulunur. Akademik ER ilişkileriyle ticari ilişkiler ayrı belgelenir.
