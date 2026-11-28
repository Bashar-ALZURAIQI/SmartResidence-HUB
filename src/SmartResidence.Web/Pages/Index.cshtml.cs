using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.Mvc.RazorPages;

namespace SmartResidence.Web.Pages;

public sealed class IndexModel : PageModel
{
    public IActionResult OnGet() => User.IsInRole("SiteAdministrator")
        ? RedirectToPage("/Admin/Workspace", new { section = "dashboard" })
        : RedirectToPage("/Resident/Portal");
}
