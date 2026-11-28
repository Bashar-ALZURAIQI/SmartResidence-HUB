using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.Mvc.RazorPages;
using Microsoft.Data.SqlClient;
using SmartResidence.Web.Data;
using SmartResidence.Web.Services;
using static SmartResidence.Web.Data.SqlGateway;

namespace SmartResidence.Web.Pages;

public sealed class NotificationsModel(SqlGateway database) : PageModel
{
    private static readonly HashSet<string> Kinds = new(StringComparer.Ordinal)
        { "Alert", "Overdue", "Status", "Contract", "News" };

    [BindProperty(SupportsGet = true)] public int SiteId { get; set; }
    [BindProperty(SupportsGet = true)] public string? Kind { get; set; }
    [BindProperty(SupportsGet = true)] public int? SourceId { get; set; }
    [BindProperty(SupportsGet = true)] public int? Occurrence { get; set; }
    [BindProperty(SupportsGet = true)] public int PageNo { get; set; } = 1;
    [BindProperty(SupportsGet = true)] public bool Unread { get; set; }
    public SqlResult Sites { get; private set; } = SqlResult.Empty;
    public SqlResult Items { get; private set; } = SqlResult.Empty;
    public bool IsDetail => Kind is not null;
    private int Actor => AccountService.Actor(User);
    private bool ValidKey => Kind is not null && Kinds.Contains(Kind) && SourceId is > 0 && Occurrence is not null;

    public async Task<IActionResult> OnGetAsync(CancellationToken token)
    {
        if (!ModelState.IsValid || PageNo is < 1 or > 100_000 || IsDetail && !ValidKey) return BadRequest();
        Sites = (await database.CallAsync("dbo.usp_WebNotificationSites", token, Param("@ActorUserId", Actor)))[0];
        if (SiteId == 0 && Sites.Rows.FirstOrDefault() is { } site) SiteId = (int)site[0]!;
        if (SiteId != 0 && !Sites.Rows.Any(row => (int)row[0]! == SiteId)) return NotFound();
        if (SiteId != 0)
            Items = (await database.CallAsync("dbo.usp_WebNotifications", token, Param("@ActorUserId", Actor),
                Param("@SiteId", SiteId), Param("@Kind", Kind), Param("@SourceId", SourceId), Param("@Occurrence", Occurrence),
                Param("@Page", IsDetail ? 1 : PageNo), Param("@UnreadOnly", !IsDetail && Unread)))[0];
        if (IsDetail && Items.Rows.Count == 0) return NotFound();
        Response.Headers.CacheControl = "no-store";
        return Page();
    }

    public async Task<IActionResult> OnPostReadAsync(CancellationToken token)
    {
        if (!ModelState.IsValid || !ValidKey || SiteId < 1) return BadRequest();
        try
        {
            await database.CallAsync("dbo.usp_WebReadNotification", token, Param("@ActorUserId", Actor),
                Param("@SiteId", SiteId), Param("@Kind", Kind), Param("@SourceId", SourceId), Param("@Occurrence", Occurrence));
            return RedirectToPage(new { siteId = SiteId, kind = Kind, sourceId = SourceId, occurrence = Occurrence });
        }
        catch (SqlException ex) when (ex.Number == 52001) { return NotFound(); }
    }
}
