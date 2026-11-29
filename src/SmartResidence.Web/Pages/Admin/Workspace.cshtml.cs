using System.Globalization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.Mvc.RazorPages;
using Microsoft.Data.SqlClient;
using SmartResidence.Web.Data;
using SmartResidence.Web.Services;
using static SmartResidence.Web.Data.SqlGateway;

namespace SmartResidence.Web.Pages.Admin;

public sealed class WorkspaceModel(SqlGateway database, ILogger<WorkspaceModel> logger, IWebHostEnvironment environment) : PageModel
{
    public static IReadOnlyDictionary<string, string> ReportTitles { get; } = new Dictionary<string, string>(StringComparer.OrdinalIgnoreCase)
    {
        ["Debt"] = "Borçlu bağımsız bölümler",
        ["Monthly"] = "Aylık tahakkuk ve tahsilat",
        ["Expenses"] = "Gider türüne göre toplamlar",
        ["Maintenance"] = "Açık ve geciken hizmet talepleri"
    };

    [BindProperty(SupportsGet = true)] public string Section { get; set; } = "dashboard";
    [BindProperty(SupportsGet = true)] public int SiteId { get; set; }
    [BindProperty(SupportsGet = true)] public int? UnitId { get; set; }
    [BindProperty(SupportsGet = true)] public int? TypeId { get; set; }
    [BindProperty(SupportsGet = true)] public int? BlockId { get; set; }
    [BindProperty(SupportsGet = true)] public string? PeriodMonth { get; set; }
    [BindProperty(SupportsGet = true)] public int? PeriodYear { get; set; }
    public DateOnly? EffectiveFrom { get; private set; }
    public DateOnly? EffectiveTo { get; private set; }
    public string DashboardPeriod => EffectiveFrom is null && EffectiveTo is null
        ? "Tüm tarihler" : $"{EffectiveFrom?.ToString("dd.MM.yyyy") ?? "Başlangıç"} – {EffectiveTo?.ToString("dd.MM.yyyy") ?? "Bugüne dek"}";
    [BindProperty(SupportsGet = true)] public int? RecordId { get; set; }
    [BindProperty(SupportsGet = true)] public int PageNo { get; set; } = 1;
    [BindProperty(SupportsGet = true)] public string? Search { get; set; }
    [BindProperty(SupportsGet = true)] public DateOnly? FromDate { get; set; }
    [BindProperty(SupportsGet = true)] public DateOnly? ToDate { get; set; }
    [BindProperty(SupportsGet = true)] public string Report { get; set; } = "Debt";
    [BindProperty] public Dictionary<string, string> Input { get; set; } = [];
    [BindProperty] public int ItemId { get; set; }
    [BindProperty] public string Operation { get; set; } = "";
    [BindProperty] public Guid OperationId { get; set; }
    [TempData] public string? Notice { get; set; }

    public string Title => WorkspaceFields.Sections[Section].Title;
    public string Action => WorkspaceFields.Sections[Section].Action;
    public SqlResult Sites { get; private set; } = SqlResult.Empty;
    public List<SqlResult> Tables { get; private set; } = [];
    public Dictionary<string, SqlResult> Options { get; } = new()
    {
        ["active"] = WorkspaceFields.Choices(("1","Etkin"),("0","Pasif")),
        ["methods"] = WorkspaceFields.Choices(("Cash","Nakit"),("Transfer","Havale"),("Card","Kart")),
        ["relations"] = WorkspaceFields.Choices(("Owner","Malik"),("Tenant","Kiracı")),
        ["statuses"] = WorkspaceFields.Choices(("Open","Açık"),("InProgress","İşlemde"),("Closed","Kapalı"),("Cancelled","İptal")),
        ["priorities"] = WorkspaceFields.Choices(("Low","Düşük"),("Normal","Normal"),("High","Yüksek"),("Urgent","Acil"))
    };

    public object?[]? Editing { get; private set; }
    public Field[] Fields => WorkspaceFields.For(Section, Editing is not null);
    public bool ActiveSite { get; private set; }
    private int? SavedRecordId { get; set; }
    public bool HasNext => Tables.FirstOrDefault() is { } first && (first.Total is int total ? PageNo * 20 < total : first.Rows.Count == 20);
    private int Actor => AccountService.Actor(User);

    public async Task<IActionResult> OnGetAsync(string? download, CancellationToken token)
    {
        if (!WorkspaceFields.Sections.ContainsKey(Section)) return NotFound();
        if (download is not null && (Section != "reports" || download is not ("xlsx" or "pdf"))) return NotFound();
        if (ModelState.Any(entry => entry.Value?.Errors.Count > 0 && entry.Key is
            (nameof(Section) or nameof(SiteId) or nameof(UnitId) or nameof(TypeId) or nameof(BlockId)
             or nameof(PeriodMonth) or nameof(PeriodYear) or nameof(RecordId) or nameof(PageNo) or nameof(Search) or nameof(FromDate) or nameof(ToDate) or nameof(Report))))
        {
            logger.LogWarning("Filtre doğrulama alanları: {Fields}", string.Join(", ", ModelState.Where(entry => entry.Value?.Errors.Count > 0).Select(entry => entry.Key)));
            return BadRequest(UiText.Message(HttpContext, "Filtre bilgileri geçersiz."));
        }
        try
        {
            if (Section == "reports" && !ReportTitles.ContainsKey(Report))
                return BadRequest(UiText.Message(HttpContext, "Rapor türü geçersiz."));
            await LoadAsync(token);
            if (download is not null)
            {
                if (!ActiveSite) return Forbid();
                var rowLimit = download == "pdf" ? 10_000 : 1_048_570;
                if (Tables[0].Rows.Count > rowLimit)
                    return BadRequest(UiText.Message(HttpContext, "Dışa aktarma satır sınırı aşıldı. Rapor kapsamını daraltın."));
                var site = (string)Sites.Rows.Single(row => (int)row[0]! == SiteId)[1]!;
                var filters = new List<string>();
                if (!Report.Equals("Expenses", StringComparison.OrdinalIgnoreCase))
                {
                    if (BlockId is int block) filters.Add($"Blok: {block}");
                    if (UnitId is int unit) filters.Add($"Bağımsız bölüm: {unit}");
                }
                if (!Report.Equals("Debt", StringComparison.OrdinalIgnoreCase))
                {
                    if (FromDate is DateOnly from) filters.Add($"Başlangıç: {from:dd.MM.yyyy}");
                    if (ToDate is DateOnly to) filters.Add($"Bitiş: {to:dd.MM.yyyy}");
                }
                var filterText = filters.Count == 0 ? "Filtre: Tümü" : string.Join(" · ", filters);
                var created = DateTime.UtcNow.AddHours(3);
                Response.Headers.CacheControl = "no-store";
                if (download == "pdf")
                    return File(ReportPdf.Create(Tables[0], ReportTitles[Report], site, filterText, created,
                        Path.Combine(environment.WebRootPath, "brand-print.png")), "application/pdf", "smartresidence-rapor.pdf");
                return File(ReportSpreadsheet.Create(Tables[0], ReportTitles[Report], site, filterText, created),
                    "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet", "smartresidence-rapor.xlsx");
            }
            return Page();
        }
        catch (UnauthorizedAccessException)
        {
            return Forbid();
        }
        catch (FormatException error)
        {
            return BadRequest(UiText.Message(HttpContext, error.Message));
        }
        catch (SqlException error) when (error.Number is 52001 or 52021)
        {
            return Forbid();
        }
    }

    public async Task<IActionResult> OnPostAsync(CancellationToken token)
    {
        if (!WorkspaceFields.Sections.ContainsKey(Section)) return NotFound();
        try
        {
            if (!ModelState.IsValid) return BadRequest(UiText.Message(HttpContext, "Form bilgileri geçersiz."));
            await LoadAsync(token);
            if (!ActiveSite && Section != "sites") return Forbid();

            await SaveAsync(token);
            if (Operation is "dues" or "payment")
            {
                try
                {
                    await database.CallAsync("dbo.usp_RefreshOverdueAlerts", token, Param("@ActorUserId", Actor), Param("@SiteId", SiteId));
                }
                catch (SqlException error)
                {
                    logger.LogWarning("Finans işlemi kaydedildi. Uyarı yenilenemedi ({Number}).", error.Number);
                }
            }

            Notice = "İşlem kaydedildi.";
            var nextSite = Section == "sites" && Operation == "delete" ? 0 : SiteId;
            return RedirectToPage(new { section = Section, siteId = nextSite, unitId = UnitId, report = Report, recordId = SavedRecordId });
        }
        catch (UnauthorizedAccessException)
        {
            return Forbid();
        }
        catch (SqlException error) when (error.Number == 52001)
        {
            return Forbid();
        }
        catch (SqlException error)
        {
            ModelState.AddModelError("", UserMessage(error));
        }
        catch (FormatException error)
        {
            ModelState.AddModelError("", error.Message);
        }

        if (Tables.Count == 0) await LoadAsync(token);
        return Page();
    }

    private async Task LoadAsync(CancellationToken token)
    {
        Sites = (await database.CallAsync("dbo.usp_WebAdminSites", token, Param("@ActorUserId", Actor)))[0];
        if (SiteId == 0 && Sites.Rows.FirstOrDefault() is { } preferred) SiteId = (int)preferred[0]!;
        var site = Sites.Rows.FirstOrDefault(row => (int)row[0]! == SiteId);
        if (site is null) throw new UnauthorizedAccessException("Seçilen siteye erişilemedi.");
        ActiveSite = site[2] is true;
        if (!ActiveSite && Section != "sites") return;
        if (ActiveSite)
        {
            var values = await database.CallAsync("dbo.usp_WebAdminOptions", token, Param("@ActorUserId", Actor), Param("@SiteId", SiteId));
            string[] keys = ["blocks","units","unitTypes","expenseTypes","accounts","staff","residents"];
            for (var index = 0; index < keys.Length; index++) Options[keys[index]] = values[index];
        }
        if (FromDate > ToDate) throw new FormatException("Başlangıç tarihi bitiş tarihini aşamaz.");
        if (Section == "dashboard") ApplyDashboardPeriod();
        Tables = Section switch
        {
            "dashboard" => await database.CallAsync("dbo.usp_WebDashboardAnalytics", token, Param("@ActorUserId", Actor), Param("@SiteId", SiteId),
                Param("@BlockId", BlockId), Param("@FromDate", EffectiveFrom), Param("@ToDate", EffectiveTo)),
            "reports" => await database.CallAsync("dbo.usp_GetSiteReport", token, Param("@ActorUserId", Actor), Param("@SiteId", SiteId),
                Param("@Report", Report), Param("@FromDate", FromDate), Param("@ToDate", ToDate), Param("@BlockId", BlockId), Param("@UnitId", UnitId)),
            _ => await database.CallAsync("dbo.usp_WebAdminRead", token, Param("@ActorUserId", Actor), Param("@SiteId", SiteId),
                Param("@Area", WorkspaceFields.Sections[Section].Area), Param("@UnitId", UnitId), Param("@Id", RecordId),
                Param("@Search", Search?.Trim()), Param("@FromDate", FromDate), Param("@ToDate", ToDate), Param("@TypeId", TypeId), Param("@Page", PageNo))
        };
        if (RecordId is int id && Action is "definition" or "resident" or "maintenance" && Tables.Count > 0)
            Editing = Tables[0].Rows.FirstOrDefault(row => row[0] is int candidate && candidate == id);
    }

    private void ApplyDashboardPeriod()
    {
        EffectiveFrom = FromDate;
        EffectiveTo = ToDate;
        if (FromDate is not null || ToDate is not null) return;
        if (!string.IsNullOrEmpty(PeriodMonth))
        {
            if (!DateOnly.TryParseExact(PeriodMonth + "-01", "yyyy-MM-dd", CultureInfo.InvariantCulture,
                    DateTimeStyles.None, out var first))
                throw new FormatException("Ay seçimi geçersiz.");
            EffectiveFrom = first;
            EffectiveTo = new(first.Year, first.Month, DateTime.DaysInMonth(first.Year, first.Month));
        }
        else if (PeriodYear is int year)
        {
            if (year is < 1900 or > 9999) throw new FormatException("Yıl 1900 ile 9999 arasında olmalıdır.");
            EffectiveFrom = new(year, 1, 1);
            EffectiveTo = new(year, 12, 31);
        }
    }

    private async Task SaveAsync(CancellationToken token)
    {
        async Task<List<SqlResult>> Call(string procedure, params SqlParameter[] arguments) =>
            await database.CallAsync("dbo." + procedure, token, [Param("@ActorUserId", Actor), .. arguments]);

        switch (Operation)
        {
            case "definition" or "delete" when Action == "definition":
                await Call("usp_WebSaveDefinition", Param("@SiteId", SiteId), Param("@Entity", WorkspaceFields.Sections[Section].Area),
                    Param("@Action", Operation == "delete" ? "Delete" : "Save"), Param("@Id", ItemId), Param("@Name", Value("name",160)),
                    Param("@Code", Value("code",24)), Param("@Active", Value("active") != "0"), Param("@BlockId", Number("block")),
                    Param("@UnitTypeId", Number("unitType")), Param("@Floor", Number("floor")), Param("@Area", Amount("area")),
                    Param("@Year", Number("year")), Param("@Amount", Amount("amount")), Param("@DueDay", Number("day")));
                break;
            case "resident" when Section == "residents":
                await Call("usp_WebSaveResident", Param("@SiteId", SiteId), Param("@ResidentId", ItemId),
                    Param("@FullName", Value("name",160)), Param("@Phone", Value("phone",32)), Param("@Email", Value("email",254)),
                    Param("@UnitId", Number("unit")), Param("@RelationshipType", Value("relation")), Param("@StartDate", Date("start")), Param("@EndDate", Date("end")));
                break;
            case "relation" when Section == "residents":
                await Call("usp_WebEditRelation", Param("@SiteId", SiteId), Param("@Id", ItemId), Param("@UnitId", Number("unit")),
                    Param("@ResidentId", Number("resident")), Param("@RelationshipType", Value("relation")), Param("@StartDate", Date("start")), Param("@EndDate", Date("end")));
                break;
            case "dues" when Section == "dues":
                await Call("usp_WebGenerateDues", Param("@SiteId", SiteId), Param("@BillingPeriod", Date("month", true)), Param("@UnitTypeId", Number("unitType")));
                break;
            case "expense" when Section == "expenses":
                await Call("usp_WebRecordAuditedExpense", Param("@AccountId", Scoped("accounts","account")), Param("@ExpenseTypeId", Number("expenseType")),
                    Param("@ExpenseDate", Date("date")), Param("@Description", Value("description",1000)), Param("@Amount", Amount("amount")),
                    Param("@DocumentNumber", Value("document",80)));
                break;
            case "payment" when Section == "payments":
                var paymentUnit = Scoped("units","unit");
                if (UnitId != paymentUnit) throw new FormatException("Önce bölümün güncel borcunu görüntüleyin.");
                if (OperationId == Guid.Empty) throw new FormatException("Ödeme işlem kimliği eksik.");
                var receipt = await Call("usp_RecordPaymentAndAllocate", Param("@UnitId", UnitId), Param("@Amount", Amount("amount")),
                    Param("@PaymentMethod", Value("method",24)), Param("@OperationId", OperationId));
                SavedRecordId = Convert.ToInt32(receipt[0].Rows[0][0]);
                break;
            case "maintenance" when Section == "maintenance":
                if (Editing is null || !Equals(Editing[0], ItemId)) throw new UnauthorizedAccessException();
                await Call("usp_UpdateMaintenanceRequest", Param("@RequestId", ItemId), Param("@Status", Value("status",16)),
                    Param("@Priority", Value("priority",10)), Param("@AssignedStaffId", Number("staff")), Param("@ResolutionNote", Value("resolution",2000)));
                break;
            case "refresh" when Section == "dashboard":
                await Call("usp_RefreshOverdueAlerts", Param("@SiteId", SiteId));
                break;
            default:
                throw new FormatException("İşlem seçimi geçersiz.");
        }
    }

    private int Scoped(string options, string key) =>
        Number(key) is int id && Options.TryGetValue(options, out var values) && values.Rows.Any(row => row[0] is int value && value == id)
            ? id : throw new FormatException("Seçim geçerli site kapsamında değil.");

    public string? Value(string key, int maximum = 100)
    {
        var value = Input.GetValueOrDefault(key)?.Trim();
        if (value?.Length > maximum) throw new FormatException("Alan uzunluğu sınırı aşıldı.");
        return string.IsNullOrEmpty(value) ? null : value;
    }

    private int? Number(string key) => Value(key) is not { } value ? null :
        int.TryParse(value, NumberStyles.Integer, CultureInfo.InvariantCulture, out var parsed) ? parsed
            : throw new FormatException("Geçerli bir tam sayı girin.");

    private decimal? Amount(string key) => Value(key) is not { } value ? null :
        decimal.TryParse(value, NumberStyles.AllowLeadingSign | NumberStyles.AllowDecimalPoint, CultureInfo.InvariantCulture, out var parsed)
        && decimal.Round(parsed, 2) == parsed && Math.Abs(parsed) < 100000000000000000m ? parsed
            : throw new FormatException("Tutarı en çok iki ondalık basamakla girin.");

    private DateOnly? Date(string key, bool month = false) => Value(key) is not { } value ? null :
        DateOnly.TryParseExact(month ? value + "-01" : value, "yyyy-MM-dd", CultureInfo.InvariantCulture, DateTimeStyles.None, out var parsed)
            ? parsed : throw new FormatException("Geçerli bir tarih girin.");

    public string DefaultValue(Field field)
    {
        if (Input.TryGetValue(field.Key, out var submitted)) return submitted;
        var index = field.Column is not null && Tables.Count > 0 ? Array.IndexOf(Tables[0].Columns, field.Column) : -1;
        if (index >= 0 && Editing is not null) return WorkspaceFields.FormValue(Editing[index]);
        if (field.Key == "unit" && UnitId.HasValue) return UnitId.Value.ToString(CultureInfo.InvariantCulture);
        return field.Default ?? "";
    }

    public static string UserMessage(SqlException error) => error.Number switch
    {
        >= 52000 and <= 52027 or >= 53001 and <= 53009 => error.Message,
        547 => "Bu kayıt ilişkili veriler nedeniyle değiştirilemedi veya silinemedi.",
        2601 or 2627 => "Aynı bilgilerle kayıt zaten var.",
        515 or 2628 or 8115 => "Zorunlu alanları ve değer aralıklarını kontrol edin.",
        _ => "Veritabanı işlemi tamamlanamadı. Yeniden deneyin."
    };
}
