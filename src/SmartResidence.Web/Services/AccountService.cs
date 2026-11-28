using System.Security.Claims;
using Microsoft.AspNetCore.Authentication.Cookies;
using Microsoft.AspNetCore.Identity;
using SmartResidence.Web.Data;
using static SmartResidence.Web.Data.SqlGateway;

namespace SmartResidence.Web.Services;

public sealed class AccountService(SqlGateway database, PasswordHasher<string> hasher)
{
    private readonly string dummyHash = hasher.HashPassword("dummy", Guid.NewGuid().ToString());

    public static int Actor(ClaimsPrincipal principal) =>
        int.TryParse(principal.FindFirstValue(ClaimTypes.NameIdentifier), out var actor) ? actor : 0;

    public async Task<ClaimsPrincipal?> AuthenticateAsync(string username, string password, CancellationToken token)
    {
        var tables = await database.CallAsync("dbo.usp_WebLogin", token, Param("@Username", username));
        var account = tables[0].Rows.FirstOrDefault();
        var hash = account?[1] as string;
        if (string.IsNullOrEmpty(hash) || !hash.StartsWith("AQ", StringComparison.Ordinal))
            hash = dummyHash;

        var valid = hasher.VerifyHashedPassword(username, hash, password) != PasswordVerificationResult.Failed;
        return account is not null && hash != dummyHash && valid
            ? Principal((int)account[0]!, username, tables[1]) : null;
    }

    public async Task<ClaimsPrincipal?> CurrentAsync(int actor, CancellationToken token)
    {
        if (actor <= 0) return null;
        var tables = await database.CallAsync("dbo.usp_WebIdentity", token, Param("@ActorUserId", actor));
        return tables[0].Rows.FirstOrDefault() is { } account
            ? Principal(actor, (string)account[0]!, tables[1]) : null;
    }

    private static ClaimsPrincipal? Principal(int actor, string username, SqlResult roles)
    {
        if (roles.Rows.Count == 0) return null;
        var claims = new List<Claim> { new(ClaimTypes.NameIdentifier, actor.ToString()), new(ClaimTypes.Name, username) };
        claims.AddRange(roles.Rows.Select(row => (string)row[0]!).Distinct().Select(role => new Claim(ClaimTypes.Role, role)));
        return new ClaimsPrincipal(new ClaimsIdentity(claims, CookieAuthenticationDefaults.AuthenticationScheme));
    }
}
