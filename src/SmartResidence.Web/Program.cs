using System.Globalization;
using System.Threading.RateLimiting;
using Microsoft.AspNetCore.Authentication;
using Microsoft.AspNetCore.Authentication.Cookies;
using Microsoft.AspNetCore.Identity;
using Microsoft.AspNetCore.Localization;
using SmartResidence.Web;
using SmartResidence.Web.Data;
using SmartResidence.Web.Services;

var builder = WebApplication.CreateBuilder(args);
CultureInfo.DefaultThreadCurrentCulture = CultureInfo.GetCultureInfo("tr-TR");
CultureInfo.DefaultThreadCurrentUICulture = CultureInfo.GetCultureInfo("tr-TR");

if (args.Contains("--hazirla"))
{
    await LocalProvisioner.RunAsync(builder.Configuration);
    return;
}

builder.Services.AddSingleton<SqlGateway>();
builder.Services.AddSingleton<AccountService>();
builder.Services.AddSingleton<ProtectedDocuments>();
builder.Services.AddSingleton<PasswordHasher<string>>();
builder.Services.AddLocalization(options => options.ResourcesPath = "Resources");
builder.Services.Configure<RequestLocalizationOptions>(options =>
{
    options.SetDefaultCulture("tr-TR").AddSupportedCultures(UiText.Cultures).AddSupportedUICultures(UiText.Cultures);
    options.RequestCultureProviders = [new CookieRequestCultureProvider()];
});
builder.Services.AddHostedService<AlertWorker>();
builder.Services.AddRazorPages(options =>
{
    options.Conventions.AuthorizeFolder("/");
    options.Conventions.AllowAnonymousToPage("/Account/Login");
    options.Conventions.AllowAnonymousToPage("/Account/Language");
    options.Conventions.AllowAnonymousToPage("/Error");
    options.Conventions.AuthorizeFolder("/Admin", "Yonetici");
    options.Conventions.AuthorizeFolder("/Resident", "Sakin");
}).AddMvcOptions(options => options.SuppressImplicitRequiredAttributeForNonNullableReferenceTypes = true)
    .AddDataAnnotationsLocalization(options =>
        options.DataAnnotationLocalizerProvider = (_, factory) => factory.Create(typeof(UiText)));
builder.Services.AddAuthentication(CookieAuthenticationDefaults.AuthenticationScheme)
    .AddCookie(options =>
    {
        options.LoginPath = "/Account/Login";
        options.AccessDeniedPath = "/Account/Denied";
        options.Cookie.Name = "SmartResidence.Session";
        options.Cookie.HttpOnly = true;
        options.Cookie.SameSite = SameSiteMode.Strict;
        options.Cookie.SecurePolicy = CookieSecurePolicy.SameAsRequest;
        options.ExpireTimeSpan = TimeSpan.FromMinutes(30);
        options.Events.OnValidatePrincipal = async context =>
        {
            var accounts = context.HttpContext.RequestServices.GetRequiredService<AccountService>();
            var existing = context.Principal;
            var current = existing is null ? null
                : await accounts.CurrentAsync(existing, context.HttpContext.RequestAborted);
            if (current is null)
            {
                context.RejectPrincipal();
                await context.HttpContext.SignOutAsync();
                return;
            }

            context.ReplacePrincipal(current);
        };
    });
builder.Services.AddAuthorizationBuilder()
    .AddPolicy("Yonetici", policy => policy.RequireRole("SiteAdministrator"))
    .AddPolicy("Sakin", policy => policy.RequireRole("Resident"));
builder.Services.AddRateLimiter(options =>
{
    options.RejectionStatusCode = StatusCodes.Status429TooManyRequests;
    options.AddPolicy("Giris", context => RateLimitPartition.GetFixedWindowLimiter(
        context.Connection.RemoteIpAddress?.ToString() ?? "yerel", _ => new FixedWindowRateLimiterOptions
        {
            PermitLimit = 15,
            Window = TimeSpan.FromMinutes(1),
            QueueLimit = 0
        }));
});
var app = builder.Build();
app.UseRequestLocalization();
app.UseExceptionHandler("/Error");
app.Use(async (context, next) =>
{
    context.Response.Headers["X-Content-Type-Options"] = "nosniff";
    context.Response.Headers["Referrer-Policy"] = "no-referrer";
    context.Response.Headers["Content-Security-Policy"] = "default-src 'self'; object-src 'none'; frame-ancestors 'none'; base-uri 'self'; form-action 'self'";
    await next();
});
app.UseStatusCodePages(async status =>
{
    var context = status.HttpContext;
    if (context.Response.StatusCode != 400 || !HttpMethods.IsPost(context.Request.Method)
        || !context.Request.Path.Equals("/Account/Login", StringComparison.OrdinalIgnoreCase))
        return;

    context.Response.ContentType = "text/html; charset=utf-8";
    context.Response.Headers.CacheControl = "no-store";
    var language = CultureInfo.CurrentUICulture;
    var direction = language.TextInfo.IsRightToLeft ? "rtl" : "ltr";
    string Text(string key) => System.Net.WebUtility.HtmlEncode(UiText.Message(context, key));
    var title = Text("Giriş formu doğrulanamadı");
    await context.Response.WriteAsync($"""
        <!doctype html><html lang="{language.Name}" dir="{direction}"><meta charset="utf-8"><title>{title}</title>
        <main><h1>{title}</h1>
        <p>{Text("Yeni bir giriş formu açıp tekrar deneyin.")}</p>
        <a href="/Account/Login">{Text("Giriş sayfasını aç")}</a></main></html>
        """);
});
app.UseStaticFiles();
app.UseRouting();
app.UseRateLimiter();
app.UseAuthentication();
app.UseAuthorization();
app.MapRazorPages();
app.MapGet("/health/local", async (HttpContext context, SqlGateway database, CancellationToken token) =>
{
    if (context.Connection.RemoteIpAddress is not { } address || !System.Net.IPAddress.IsLoopback(address))
        return Results.NotFound();
    try
    {
        await database.CallAsync("dbo.usp_WebAlertSites", token);
        return Results.Text("SQL bağlantısı hazır.");
    }
    catch (Exception error) when (error is Microsoft.Data.SqlClient.SqlException or InvalidOperationException)
    {
        return Results.Text("SQL bağlantısı hazır değil.", statusCode: 503);
    }
}).AllowAnonymous();

var eventName = builder.Configuration["SmartResidence:StopEvent"];
using var shutdown = OperatingSystem.IsWindows() && !string.IsNullOrEmpty(eventName)
    ? new EventWaitHandle(false, EventResetMode.ManualReset, eventName)
    : null;
var shutdownRegistration = shutdown is null ? null : ThreadPool.RegisterWaitForSingleObject(
    shutdown, (_, _) => app.Lifetime.StopApplication(), null, Timeout.Infinite, executeOnlyOnce: true);
try { app.Run(); }
finally { shutdownRegistration?.Unregister(null); }
