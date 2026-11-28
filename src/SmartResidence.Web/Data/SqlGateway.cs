using System.Data;
using Microsoft.Data.SqlClient;

namespace SmartResidence.Web.Data;

public sealed record SqlResult(string[] Columns, List<object?[]> Rows, int? Total = null)
{
    public static readonly SqlResult Empty = new([], []);
}

public sealed class SqlGateway(IConfiguration configuration)
{
    public static SqlParameter Param(string name, object? value) => value switch
    {
        int number => new(name, SqlDbType.Int) { Value = number },
        bool flag => new(name, SqlDbType.Bit) { Value = flag },
        decimal amount => new(name, SqlDbType.Decimal) { Precision = 19, Scale = 2, Value = amount },
        Guid key => new(name, SqlDbType.UniqueIdentifier) { Value = key },
        DateOnly date => new(name, SqlDbType.Date) { Value = date.ToDateTime(TimeOnly.MinValue) },
        string text => new(name, SqlDbType.NVarChar, Math.Max(1, text.Length)) { Value = text },
        null => new(name, SqlDbType.NVarChar, 1) { Value = DBNull.Value },
        _ => throw new ArgumentException("Desteklenmeyen SQL parametresi.", nameof(value))
    };

    public async Task<List<SqlResult>> CallAsync(string procedure, CancellationToken token, params SqlParameter[] parameters)
    {
        var database = configuration.GetConnectionString("SmartResidence")
            ?? throw new InvalidOperationException("Yerel veritabanı bağlantısı yapılandırılmadı.");
        var secret = configuration["Database:ApplicationRolePassword"];
        var settings = new SqlConnectionStringBuilder(database);
        if (!settings.IntegratedSecurity)
            throw new InvalidOperationException("Windows kimlik doğrulaması gerekir.");

        // Uygulama rolü kapanana kadar bağlantıda kalır, bu yüzden bu modda havuz kullanılmaz.
        if (!string.IsNullOrWhiteSpace(secret))
            settings.Pooling = false;
        await using var connection = new SqlConnection(settings.ConnectionString);
        await connection.OpenAsync(token);
        if (!string.IsNullOrWhiteSpace(secret))
        {
            await using var role = new SqlCommand("sys.sp_setapprole", connection) { CommandType = CommandType.StoredProcedure };
            role.Parameters.Add(Param("@rolename", "SmartResidenceWeb"));
            role.Parameters.Add(Param("@password", secret));
            await role.ExecuteNonQueryAsync(token);
        }

        await using var check = new SqlCommand(
            "SELECT CASE WHEN USER_NAME()=N'SmartResidenceWeb' OR (IS_ROLEMEMBER(N'SmartResidenceApp')=1 AND IS_ROLEMEMBER(N'db_owner')=0 AND IS_SRVROLEMEMBER(N'sysadmin')=0) THEN 1 ELSE 0 END;",
            connection);
        if ((int)(await check.ExecuteScalarAsync(token) ?? 0) != 1)
            throw new InvalidOperationException("Bağlantı en az yetkili web rolüne geçirilmedi.");

        await using var command = new SqlCommand(procedure, connection) { CommandType = CommandType.StoredProcedure };
        command.Parameters.AddRange(parameters);
        await using var reader = await command.ExecuteReaderAsync(token);
        var tables = new List<SqlResult>();
        do
        {
            if (reader.FieldCount == 0) continue;
            var hasTotal = reader.GetName(reader.FieldCount - 1) == "__Total";
            var names = Enumerable.Range(0, reader.FieldCount - (hasTotal ? 1 : 0)).Select(reader.GetName).ToArray();
            int? total = null;
            var rows = new List<object?[]>();
            while (await reader.ReadAsync(token))
            {
                var row = new object?[names.Length];
                for (var index = 0; index < names.Length; index++)
                    row[index] = reader.IsDBNull(index) ? null : reader.GetValue(index);
                rows.Add(row);
                if (hasTotal) total = reader.GetInt32(names.Length);
            }

            tables.Add(new SqlResult(names, rows, total));
        } while (await reader.NextResultAsync(token));

        return tables;
    }
}
