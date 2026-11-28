using System.Security.Claims;
using Microsoft.AspNetCore.Authentication.Cookies;
using Microsoft.AspNetCore.Identity;
using SmartResidence.Web.Data;
using static SmartResidence.Web.Data.SqlGateway;

namespace SmartResidence.Web.Services;

public sealed class AccountService(SqlGateway database, PasswordHasher<string> hasher)
{
    private readonly string dummyHash = hasher.HashPassword("dummy", Guid.NewGuid().ToString());
    private const string StampClaim = "SmartResidence.SecurityStamp";

    public static bool ValidNewPassword(string value) =>
        value.Length is >= 14 and <= 128 && !string.IsNullOrWhiteSpace(value) && !value.Any(char.IsControl);

    public static int Actor(ClaimsPrincipal principal) =>
        int.TryParse(principal.FindFirstValue(ClaimTypes.NameIdentifier), out var actor) ? actor : 0;

    public async Task<ClaimsPrincipal?> AuthenticateAsync(string username, string password, CancellationToken token)
    {
        var tables = await database.CallAsync("dbo.usp_WebSessionLogin", token, Param("@Username", username));
        var account = tables[0].Rows.FirstOrDefault();
        var hash = account?[1] as string;
        if (string.IsNullOrEmpty(hash) || !hash.StartsWith("AQ", StringComparison.Ordinal))
            hash = dummyHash;

        var valid = hasher.VerifyHashedPassword(username, hash, password) != PasswordVerificationResult.Failed;
        return account is not null && hash != dummyHash && valid
            ? Principal((int)account[0]!, username, (Guid)account[2]!, tables[1]) : null;
    }

    public async Task<ClaimsPrincipal?> CurrentAsync(ClaimsPrincipal previous, CancellationToken token)
    {
        var actor = Actor(previous);
        if (actor <= 0) return null;
        if (!Guid.TryParse(previous.FindFirstValue(StampClaim), out var stamp)) return null;
        var tables = await database.CallAsync("dbo.usp_WebSessionIdentity", token, Param("@ActorUserId", actor));
        return tables[0].Rows.FirstOrDefault() is { } account && Equals(account[1], stamp)
            ? Principal(actor, (string)account[0]!, stamp, tables[1]) : null;
    }

    public async Task<bool> ChangePasswordAsync(ClaimsPrincipal principal, string current, string replacement, CancellationToken token)
    {
        var username = principal.Identity?.Name;
        var actor = Actor(principal);
        if (username is null || actor <= 0) return false;
        var result = await database.CallAsync("dbo.usp_WebSessionLogin", token, Param("@Username", username));
        if (result[0].Rows.FirstOrDefault() is not { } row || !Equals(row[0], actor)
            || row[1] is not string hash || !hash.StartsWith("AQ", StringComparison.Ordinal)
            || hasher.VerifyHashedPassword(username, hash, current) == PasswordVerificationResult.Failed)
            return false;
        await database.CallAsync("dbo.usp_WebChangeOwnPassword", token, Param("@ActorUserId", actor),
            Param("@PreviousHash", hash), Param("@NewHash", hasher.HashPassword(username, replacement)));
        return true;
    }

    private static ClaimsPrincipal? Principal(int actor, string username, Guid stamp, SqlResult roles)
    {
        if (roles.Rows.Count == 0) return null;
        var claims = new List<Claim>
        {
            new(ClaimTypes.NameIdentifier, actor.ToString()), new(ClaimTypes.Name, username),
            new(StampClaim, stamp.ToString("D"))
        };
        claims.AddRange(roles.Rows.Select(row => (string)row[0]!).Distinct().Select(role => new Claim(ClaimTypes.Role, role)));
        return new ClaimsPrincipal(new ClaimsIdentity(claims, CookieAuthenticationDefaults.AuthenticationScheme));
    }
}
