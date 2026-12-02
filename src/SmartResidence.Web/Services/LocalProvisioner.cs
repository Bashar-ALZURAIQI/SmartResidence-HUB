using System.Data;
using System.Security.Cryptography;
using System.Text.RegularExpressions;
using Microsoft.AspNetCore.Identity;
using Microsoft.Data.SqlClient;
using static SmartResidence.Web.Data.SqlGateway;

namespace SmartResidence.Web.Services;

internal static class LocalProvisioner
{
    public static async Task RunAsync(IConfiguration config)
    {
        var setting = new SqlConnectionStringBuilder(config.GetConnectionString("SmartResidence"));
        var isProjectDatabase = setting.InitialCatalog is "SmartResidenceDB" or "SmartResidenceDB_Phase3Test"
            || Regex.IsMatch(setting.InitialCatalog, @"\ASmartResidenceDB_Isolated_[a-zA-Z0-9_]{1,48}\z");
        if (!setting.IntegratedSecurity || !isProjectDatabase)
            throw new InvalidOperationException("Yalnızca yerel proje veritabanı ve Windows kimliği kullanılabilir.");

        var appSecret = config["Database:ApplicationRolePassword"];
        if (string.IsNullOrEmpty(appSecret) || appSecret.Length < 32 || appSecret.Length > 128 || appSecret.Any(char.IsControl))
            throw new InvalidOperationException("Uygulama rolü için 32–128 karakterlik yerel sır gerekir.");

        var usernames = new[] { "ornek-yonetici-01", "ornek-sakin-01-1" };
        var passwords = new[] { config["Demo:AdminPassword"], config["Demo:ResidentPassword"] };
        if (passwords.Any(p => string.IsNullOrWhiteSpace(p) || p.Length < 14 || p.Length > 128)
            || passwords[0] == passwords[1])
            throw new InvalidOperationException("İki farklı, 14–128 karakterlik yerel gösterim parolası gerekir.");

        var multi = new (string Username, string? Password)[]
        {
            ("nur-yonetici-01", config["Demo:NurAdmin1Password"]),
            ("nur-yonetici-02", config["Demo:NurAdmin2Password"]),
            ("selam-yonetici-01", config["Demo:SelamAdmin1Password"]),
            ("selam-yonetici-02", config["Demo:SelamAdmin2Password"])
        };
        var supplied = multi.Where(entry => !string.IsNullOrWhiteSpace(entry.Password)).ToArray();
        if (supplied.Length is > 0 and < 4)
            throw new InvalidOperationException("Dört çoklu yönetici parolası birlikte verilmelidir.");
        if (supplied.Length == 4)
        {
            if (supplied.Any(entry => !AccountService.ValidNewPassword(entry.Password!)))
                throw new InvalidOperationException("Çoklu yönetici parolaları 14–128 karakter olmalıdır.");
            if (supplied.Select(entry => entry.Password).Distinct(StringComparer.Ordinal).Count() != 4)
                throw new InvalidOperationException("Her çoklu yönetici parolası ayrı olmalıdır.");
        }

        await using var db = new SqlConnection(setting.ConnectionString);
        await db.OpenAsync();
        await using var transaction = (SqlTransaction)await db.BeginTransactionAsync();
        var hasher = new PasswordHasher<string>();
        for (var i = 0; i < usernames.Length; i++)
        {
            await using var update = new SqlCommand("UPDATE dbo.Users SET PasswordHash=@Hash WHERE Username=@Name AND IsActive=1;", db, transaction);
            update.Parameters.Add(Param("@Hash", hasher.HashPassword(usernames[i], passwords[i]!)));
            update.Parameters.Add(Param("@Name", usernames[i]));
            if (await update.ExecuteNonQueryAsync() != 1)
                throw new InvalidOperationException("Yerel sentetik hesap bulunamadı.");
        }

        if (supplied.Length == 4)
        {
            foreach (var entry in multi)
            {
                await using var update = new SqlCommand(
                    "UPDATE dbo.Users SET PasswordHash=@Hash WHERE Username=@Name AND IsActive=1;", db, transaction);
                update.Parameters.Add(Param("@Hash", hasher.HashPassword(entry.Username, entry.Password!)));
                update.Parameters.Add(Param("@Name", entry.Username));
                if (await update.ExecuteNonQueryAsync() == 0)
                    Console.WriteLine($"Çoklu yönetici hesabı bulunamadı, atlandı: {entry.Username}");
            }
        }

        await using var role = new SqlCommand("dbo.usp_SetupWebApplicationRole", db, transaction) { CommandType = CommandType.StoredProcedure };
        role.Parameters.Add(Param("@Secret", appSecret));
        await role.ExecuteNonQueryAsync();
        await transaction.CommitAsync();
        Console.WriteLine("Yerel uygulama rolü ve sentetik hesaplar hazır.");
    }
}
