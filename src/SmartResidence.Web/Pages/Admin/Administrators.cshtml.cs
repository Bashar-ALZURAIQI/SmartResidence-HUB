using Microsoft.AspNetCore.Identity;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.Mvc.RazorPages;
using Microsoft.Data.SqlClient;
using SmartResidence.Web.Data;
using SmartResidence.Web.Services;
using static SmartResidence.Web.Data.SqlGateway;

namespace SmartResidence.Web.Pages.Admin;

public sealed class AdministratorsModel(SqlGateway database, PasswordHasher<string> hasher) : PageModel
{
    public static IReadOnlyDictionary<string, string> Actions { get; } = new Dictionary<string, string>
    {
        ["Create"] = "Yönetici oluşturma",
        ["Update"] = "Yönetici güncelleme",
        ["PasswordReset"] = "Parola sıfırlama",
        ["SiteGrant"] = "Site yetkisi ekleme",
        ["SiteRevoke"] = "Site yetkisi kaldırma",
        ["Activate"] = "Hesabı etkinleştirme",
        ["Deactivate"] = "Hesabı pasife alma"
    };

    [BindProperty(SupportsGet = true)] public int SiteId { get; set; }
    [BindProperty(SupportsGet = true)] public int? Id { get; set; }
    [BindProperty(SupportsGet = true)] public string? Search { get; set; }
    [BindProperty(SupportsGet = true)] public string Status { get; set; } = "All";
    [BindProperty(SupportsGet = true)] public int PageNo { get; set; } = 1;

    [BindProperty] public string Username { get; set; } = "";
    [BindProperty] public bool Active { get; set; } = true;
    [BindProperty] public string? NewPassword { get; set; }
    [BindProperty] public string? RepeatPassword { get; set; }
    [BindProperty] public int[] SelectedSiteIds { get; set; } = [];
    [BindProperty] public int GrantSiteId { get; set; }
    [BindProperty] public int RevokeSiteId { get; set; }
    [BindProperty] public string Operation { get; set; } = "";
    [TempData] public string? Notice { get; set; }

    public SqlResult Accounts { get; private set; } = SqlResult.Empty;
    public SqlResult Assignments { get; private set; } = SqlResult.Empty;
    public SqlResult Sites { get; private set; } = SqlResult.Empty;
    public SqlResult History { get; private set; } = SqlResult.Empty;
    public IReadOnlyDictionary<int, string[]> SiteNames { get; private set; } = new Dictionary<int, string[]>();
    public IReadOnlyDictionary<int, int[]> SiteIds { get; private set; } = new Dictionary<int, int[]>();
    public object?[]? Selected { get; private set; }
    public bool SelectedCanManage { get; private set; }
    public bool SelectedIsSelf { get; private set; }
    public int ActorId => Actor;
    public int DefaultSiteId { get; private set; }
    public bool CanGrantMore => Selected is not null && Id != Actor
        && Sites.Rows.Any(row => row[2] is true && !TargetSiteIds.Contains((int)row[0]!));
    public IReadOnlyList<int> TargetSiteIds { get; private set; } = [];
    private int Actor => AccountService.Actor(User);

    public async Task<IActionResult> OnGetAsync(CancellationToken token)
    {
        if (!ValidFilters()) return BadRequest();
        try { return await LoadAsync(true, token); }
        catch (SqlException ex) when (ex.Number == 52001) { return Forbid(); }
    }

    public async Task<IActionResult> OnPostAsync(CancellationToken token)
    {
        if (!ValidFilters()) return BadRequest();
        if (Operation is not ("create" or "update" or "grant" or "revoke")) return BadRequest();
        Username = Username?.Trim() ?? "";
        if (Operation is "create" or "update")
        {
            if (!ValidUsername()) ModelState.AddModelError("", "Kullanıcı adı geçersiz.");
            if ((Operation == "create" || !string.IsNullOrEmpty(NewPassword) || !string.IsNullOrEmpty(RepeatPassword))
                && (NewPassword is null || !AccountService.ValidNewPassword(NewPassword) || NewPassword != RepeatPassword))
                ModelState.AddModelError("", "14–128 karakterlik eşleşen parolalar girin.");
        }

        try
        {
            if (!ModelState.IsValid) return await LoadAsync(false, token);
            var hash = string.IsNullOrEmpty(NewPassword) ? null : hasher.HashPassword(Username, NewPassword);
            switch (Operation)
            {
                case "create":
                    if (SelectedSiteIds.Length == 0)
                    {
                        ModelState.AddModelError("", "En az bir site seçin.");
                        return await LoadAsync(false, token);
                    }
                    var data = await database.CallAsync("dbo.usp_WebSaveAdministrator", token,
                        Param("@ActorUserId", Actor), Param("@Id", (int?)null), Param("@Username", Username),
                        Param("@Active", Active), Param("@Hash", hash),
                        Param("@SiteIds", string.Join(',', SelectedSiteIds.Distinct())));
                    Id = (int)data[0].Rows[0][0]!;
                    Notice = "Yönetici hesabı oluşturuldu.";
                    break;
                case "update":
                    if (Id is not int updateId || updateId <= 0) return BadRequest();
                    await database.CallAsync("dbo.usp_WebSaveAdministrator", token,
                        Param("@ActorUserId", Actor), Param("@Id", updateId), Param("@Username", Username),
                        Param("@Active", Active), Param("@Hash", hash), Param("@SiteIds", (string?)null));
                    Notice = "Yönetici hesabı güncellendi.";
                    break;
                case "grant":
                    if (Id is not int grantId || grantId <= 0 || GrantSiteId <= 0) return BadRequest();
                    await database.CallAsync("dbo.usp_WebSetAdministratorSite", token,
                        Param("@ActorUserId", Actor), Param("@UserId", grantId), Param("@SiteId", GrantSiteId),
                        Param("@Grant", true));
                    Notice = "Site yetkisi eklendi.";
                    break;
                case "revoke":
                    if (Id is not int revokeId || revokeId <= 0 || RevokeSiteId <= 0) return BadRequest();
                    await database.CallAsync("dbo.usp_WebSetAdministratorSite", token,
                        Param("@ActorUserId", Actor), Param("@UserId", revokeId), Param("@SiteId", RevokeSiteId),
                        Param("@Grant", false));
                    Notice = "Site yetkisi kaldırıldı.";
                    break;
                default:
                    return BadRequest();
            }
            return RedirectToPage(new { siteId = SiteId, id = Id, search = Search, status = Status, pageNo = PageNo });
        }
        catch (SqlException ex) when (ex.Number == 52001)
        {
            ModelState.AddModelError("", "Bu işlem için yetkiniz yok.");
            return await LoadAsync(false, token);
        }
        catch (SqlException ex) when (ex.Number is 52002 or 52003 or 53001)
        {
            ModelState.AddModelError("", UiText.Message(HttpContext, ex.Message));
            return await LoadAsync(false, token);
        }
        catch (SqlException ex) when (ex.Number is 53043 or 2601 or 2627)
        {
            ModelState.AddModelError("", "Kullanıcı adı kullanımda.");
            return await LoadAsync(false, token);
        }
    }

    private bool ValidFilters() =>
        ModelState.IsValid && PageNo is >= 1 and <= 100_000 && (Search is null || Search.Length <= 100)
        && Status is "All" or "Active" or "Inactive" && SiteId >= 0;

    private bool ValidUsername() =>
        Username.Length is >= 3 and <= 100 && !Username.Any(c => char.IsWhiteSpace(c) || char.IsControl(c));

    private async Task<IActionResult> LoadAsync(bool populate, CancellationToken token)
    {
        var results = await database.CallAsync("dbo.usp_WebAdministrators", token,
            Param("@ActorUserId", Actor), Param("@SiteId", SiteId == 0 ? null : SiteId),
            Param("@Search", string.IsNullOrWhiteSpace(Search) ? null : Search.Trim()),
            Param("@Active", Status switch { "Active" => true, "Inactive" => false, _ => (bool?)null }),
            Param("@Page", PageNo));
        Accounts = results[0];
        Assignments = results[1];
        Sites = results[2];
        History = results[3];
        DefaultSiteId = Sites.Rows.FirstOrDefault(row => row[2] is true) is { } first ? (int)first[0]! : 0;
        if (SiteId > 0 && !Sites.Rows.Any(row => (int)row[0]! == SiteId && row[2] is true)) return Forbid();

        SiteNames = Assignments.Rows.GroupBy(row => (int)row[0]!)
            .ToDictionary(group => group.Key, group => group.Select(row => (string)row[2]!).ToArray());
        SiteIds = Assignments.Rows.GroupBy(row => (int)row[0]!)
            .ToDictionary(group => group.Key, group => group.Select(row => (int)row[1]!).ToArray());

        if (Id is int id)
        {
            Selected = Accounts.Rows.FirstOrDefault(row => (int)row[0]! == id);
            if (Selected is null)
            {
                Id = null;
                Response.Headers.CacheControl = "no-store";
                return Page();
            }
            SelectedCanManage = Selected[4] is true;
            SelectedIsSelf = id == Actor;
            TargetSiteIds = SiteIds.GetValueOrDefault(id, []);
            if (populate)
            {
                Username = (string)Selected[1]!;
                Active = Selected[2] is true;
            }
        }
        Response.Headers.CacheControl = "no-store";
        return Page();
    }
}
