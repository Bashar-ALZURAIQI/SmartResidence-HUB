using System.Globalization;
using SmartResidence.Web.Data;
using SmartResidence.Web.Services;

namespace SmartResidence.Web.Models;

public sealed record TableView(SqlResult Data, string? Title = null, string? Section = null,
    int SiteId = 0, int? UnitId = null, int PageNo = 1, bool Edit = false, bool Delete = false, bool Details = false,
    IReadOnlySet<int>? ReceiptIds = null)
{
    public static string Present(object? value, string column = "") =>
        value is DateTime date && CultureInfo.CurrentCulture.Name != "tr-TR"
            ? date.ToString(date.TimeOfDay == TimeSpan.Zero ? "d" : "g", CultureInfo.CurrentCulture)
            : Display(value, column);

    public static string Display(object? value, string column = "") => value switch
    {
        null => "—",
        bool active => active ? "Evet" : "Hayır",
        DateTime date => date.TimeOfDay == TimeSpan.Zero ? date.ToString("dd.MM.yyyy") : date.ToString("dd.MM.yyyy HH:mm"),
        decimal amount when column == "Brüt alan" => amount.ToString("N2") + " m²",
        decimal amount => amount.ToString("N2") + " ₺",
        "Open" => "Açık", "InProgress" => "İşlemde", "Closed" => "Kapalı", "Cancelled" => "İptal",
        "Low" => "Düşük", "Normal" => "Normal", "High" => "Yüksek", "Urgent" => "Acil",
        IFormattable formattable => formattable.ToString(null, CultureInfo.GetCultureInfo("tr-TR")),
        _ => value.ToString() ?? ""
    };

    public static string Column(string value) => value switch
    {
        "SiteId" => "Site kimliği", "BlockId" => "Blok kimliği", "UnitId" => "Bölüm kimliği",
        "UnitNumber" => "Bölüm", "OutstandingDebt" => "Kalan borç", "LateFeeReviewAmount" => "İnceleme farkı",
        "ReportMonth" => "Ay", "AccruedAmount" => "Tahakkuk", "CollectedAmount" => "Tahsilat",
        "ExpenseTypeId" => "Tür kimliği", "ExpenseType" => "Gider türü", "TotalAmount" => "Toplam tutar",
        "RequestId" => "Talep kimliği", "CategoryId" => "Kategori kimliği", "AssignedStaffId" => "Görevli kimliği",
        "Priority" => "Öncelik", "Status" => "Durum", "OpenedAt" => "Açılış", "TargetDate" => "Hedef",
        "IsOverdue" => "Gecikmiş", _ => value
    };
}

public sealed record FormView(Field[] Fields, IReadOnlyDictionary<string, SqlResult> Options, Func<Field,string> Value,
    string IdPrefix);
