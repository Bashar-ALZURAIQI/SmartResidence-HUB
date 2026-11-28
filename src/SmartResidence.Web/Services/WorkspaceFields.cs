using System.Globalization;
using SmartResidence.Web.Data;

namespace SmartResidence.Web.Services;

public sealed record Field(string Key, string Label, string Type, string? Column = null,
    string? Options = null, bool Optional = false, string? Default = null);

public static class WorkspaceFields
{
    public static readonly IReadOnlyDictionary<string, (string Title, string Area, string Action)> Sections =
        new Dictionary<string, (string, string, string)>
        {
            ["dashboard"] = ("Genel bakış", "", "none"),
            ["sites"] = ("Siteler", "Site", "definition"),
            ["blocks"] = ("Bloklar", "Block", "definition"),
            ["units"] = ("Bağımsız bölümler", "Unit", "definition"),
            ["unit-types"] = ("Bölüm türleri", "UnitType", "definition"),
            ["tariffs"] = ("Aidat tarifeleri", "Tariff", "definition"),
            ["expense-types"] = ("Gider türleri", "ExpenseType", "definition"),
            ["residents"] = ("Sakinler ve ikamet", "Residents", "resident"),
            ["dues"] = ("Aidat tahakkuku", "Dues", "dues"),
            ["expenses"] = ("Gider yönetimi", "Expenses", "expense"),
            ["payments"] = ("Ödeme ve borç", "Debt", "payment"),
            ["maintenance"] = ("Arıza ve hizmet talepleri", "Maintenance", "maintenance"),
            ["announcements"] = ("Duyurular", "Announcements", "none"),
        ["reports"] = ("Raporlar", "", "none")
        };

    public static Field[] For(string section, bool edit) => section switch
    {
        "sites" => [new("name","Site adı","text","Ad"),new("code","Site kodu","text","Kod"), Active()],
        "blocks" => [new("name","Blok adı","text","Ad"), Active()],
        "units" => [new("name","Bölüm numarası","text","Numara"), new("block","Blok","select","Blok kimliği","blocks"),
            new("unitType","Bölüm türü","select","Tür kimliği","unitTypes"), new("floor","Kat","number","Kat"),
            new("area","Brüt alan (m²)","decimal","Brüt alan"), Active()],
        "unit-types" or "expense-types" => [new("name","Ad","text","Ad")],
        "tariffs" => [new("unitType","Bölüm türü","select","Tür kimliği","unitTypes"),new("year","Yıl","number","Yıl"),
            new("amount","Aylık tutar (TRY)","decimal","Aylık tutar"),new("day","Son ödeme günü","number","Vade günü")],
        "residents" => edit
            ? [new("name","Ad soyad","text","Ad soyad"),new("phone","Telefon","tel","Telefon",Optional:true),
                new("email","E-posta","email","E-posta",Optional:true)]
            : [new("name","Ad soyad","text"),new("phone","Telefon","tel",Optional:true),
                new("email","E-posta","email",Optional:true),.. Relation(false)],
        "dues" => [new("month","Tahakkuk ayı","month"),new("unitType","Bölüm türü","select",Options:"unitTypes",Optional:true)],
        "expenses" => [new("date","Gider tarihi","date"),new("expenseType","Gider türü","select",Options:"expenseTypes"),
            new("description","Açıklama","textarea"),new("amount","Tutar (TRY)","decimal"),
            new("document","Belge numarası","text"),new("account","Ödeyen hesap","select",Options:"accounts")],
        "payments" => [new("unit","Bağımsız bölüm","select",Options:"units"),new("amount","Tutar (TRY)","decimal"),
            new("method","Ödeme yöntemi","select",Options:"methods")],
        "maintenance" when edit => [new("status","Durum","select","Durum","statuses"),
            new("priority","Öncelik","select","Öncelik","priorities"),new("staff","Görevli","select","Görevli kimliği","staff",true),
            new("resolution","Çözüm notu","textarea","Çözüm",Optional:true)],
        _ => []
    };

    public static Field[] Relation(bool selectResident = true) =>
        [.. (selectResident ? new[] { new Field("resident","Sakin","select",Options:"residents") } : []),
        new("unit","Bağımsız bölüm","select",Options:"units"),new("relation","İlişki türü","select",Options:"relations"),
        new("start","Başlangıç tarihi","date"),new("end","Bitiş tarihi","date",Optional:true)];

    public static string FormValue(object? value) => value switch
    {
        DateTime date => date.ToString("yyyy-MM-dd", CultureInfo.InvariantCulture),
        bool flag => flag ? "1" : "0",
        IFormattable formattable => formattable.ToString(null, CultureInfo.InvariantCulture),
        _ => value?.ToString() ?? ""
    };

    public static SqlResult Choices(params (string Key, string Label)[] values) =>
        new(["Değer","Ad"], values.Select(value => new object?[] { value.Key, value.Label }).ToList());

    private static Field Active() => new("active","Durum","select","Etkin","active",Default:"1");
}
