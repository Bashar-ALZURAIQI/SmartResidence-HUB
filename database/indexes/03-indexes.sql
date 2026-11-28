-- Kapsam, tarih ve ilişki sorguları için başlangıç indeksleri.
CREATE INDEX IX_Units_SiteId_UnitTypeId_IsActive ON dbo.Units (SiteId,UnitTypeId,IsActive);
CREATE INDEX IX_UnitResidents_ResidentId_StartDate_EndDate_UnitId ON dbo.UnitResidents (ResidentId,StartDate,EndDate,UnitId);
CREATE INDEX IX_Users_ResidentId ON dbo.Users (ResidentId);
CREATE INDEX IX_UserRoles_SiteId_RoleId_UserId ON dbo.UserRoles (SiteId,RoleId,UserId);
CREATE INDEX IX_DuesAccruals_UnitId_DueDate ON dbo.DuesAccruals (UnitId,DueDate);
CREATE INDEX IX_Payments_UnitId_PaymentDate ON dbo.Payments (UnitId,PaymentDate);
CREATE INDEX IX_PaymentAllocations_AccrualId_PaymentId ON dbo.PaymentAllocations (AccrualId,PaymentId);
CREATE INDEX IX_Expenses_AccountId_ExpenseDate ON dbo.Expenses (AccountId,ExpenseDate);
CREATE INDEX IX_Expenses_ExpenseTypeId_ExpenseDate ON dbo.Expenses (ExpenseTypeId,ExpenseDate);
CREATE INDEX IX_MaintenanceRequests_SiteId_Status_TargetDate ON dbo.MaintenanceRequests (SiteId,Status,TargetDate);
CREATE INDEX IX_MaintenanceRequests_UnitId_OpenedAt ON dbo.MaintenanceRequests (UnitId,OpenedAt);
CREATE INDEX IX_MaintenanceStatusHistory_RequestId_ChangedAt ON dbo.MaintenanceStatusHistory (RequestId,ChangedAt);
CREATE INDEX IX_Announcements_SiteId_PublishedAt ON dbo.Announcements (SiteId,PublishedAt);
CREATE UNIQUE INDEX IX_Alerts_UnitId_AlertType ON dbo.Alerts (UnitId,AlertType) WHERE ClosedAt IS NULL;
CREATE INDEX IX_AuditLogs_SiteId_OccurredAt ON dbo.AuditLogs (SiteId,OccurredAt);
