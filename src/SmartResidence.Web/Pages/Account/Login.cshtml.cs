using System.ComponentModel.DataAnnotations;
using Microsoft.AspNetCore.Authentication;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.Mvc.RazorPages;
using Microsoft.AspNetCore.RateLimiting;
using SmartResidence.Web.Services;

namespace SmartResidence.Web.Pages.Account;

[EnableRateLimiting("Giris")]
[ResponseCache(NoStore = true, Location = ResponseCacheLocation.None)]
public sealed class LoginModel(AccountService accounts) : PageModel
{
    [BindProperty, Required(ErrorMessage = "Kullanıcı adı gerekli."), StringLength(100, ErrorMessage = "Kullanıcı adı en çok 100 karakter olabilir.")]
    public string Username { get; set; } = "";

    [BindProperty, Required(ErrorMessage = "Parola gerekli."), StringLength(128, ErrorMessage = "Parola en çok 128 karakter olabilir.")]
    public string Password { get; set; } = "";

    public IActionResult OnGet() => User.Identity?.IsAuthenticated == true ? RedirectToPage("/Index") : Page();

    public async Task<IActionResult> OnPostAsync(CancellationToken token)
    {
        if (!ModelState.IsValid) return Page();
        var principal = await accounts.AuthenticateAsync(Username.Trim(), Password, token);
        if (principal is null)
        {
            ModelState.AddModelError(string.Empty, "Kullanıcı adı veya parola geçersiz.");
            return Page();
        }

        await HttpContext.SignInAsync(principal);
        return RedirectToPage("/Index");
    }
}
