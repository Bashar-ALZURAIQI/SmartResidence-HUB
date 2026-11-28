using Microsoft.AspNetCore.Authentication;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.Mvc.RazorPages;
using Microsoft.AspNetCore.RateLimiting;
using Microsoft.Data.SqlClient;
using SmartResidence.Web.Services;

namespace SmartResidence.Web.Pages.Account;

[EnableRateLimiting("Giris")]
[ResponseCache(NoStore = true, Location = ResponseCacheLocation.None)]
public sealed class PasswordModel(AccountService accounts) : PageModel
{
    [BindProperty] public string CurrentPassword { get; set; } = "";
    [BindProperty] public string NewPassword { get; set; } = "";
    [BindProperty] public string RepeatPassword { get; set; } = "";

    public async Task<IActionResult> OnPostAsync(CancellationToken token)
    {
        if (!ModelState.IsValid || CurrentPassword is null || CurrentPassword.Length is < 1 or > 128
            || NewPassword is null || !AccountService.ValidNewPassword(NewPassword) || NewPassword != RepeatPassword || NewPassword == CurrentPassword)
        {
            ModelState.AddModelError("", "Mevcut paroladan farklı, 14–128 karakterlik eşleşen parola girin.");
            return Page();
        }
        try
        {
            if (!await accounts.ChangePasswordAsync(User, CurrentPassword, NewPassword, token))
            {
                ModelState.AddModelError("", "Mevcut parola doğrulanamadı.");
                return Page();
            }
        }
        catch (SqlException ex) when (ex.Number == 53044)
        {
            ModelState.AddModelError("", "Hesap değişti. Tekrar giriş yapın.");
            return Page();
        }
        await HttpContext.SignOutAsync();
        return RedirectToPage("/Account/Login");
    }
}
