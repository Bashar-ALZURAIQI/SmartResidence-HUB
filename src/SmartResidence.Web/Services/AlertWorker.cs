using Microsoft.Data.SqlClient;
using SmartResidence.Web.Data;
using static SmartResidence.Web.Data.SqlGateway;

namespace SmartResidence.Web.Services;

public sealed class AlertWorker(SqlGateway database, ILogger<AlertWorker> logger) : BackgroundService
{
    protected override async Task ExecuteAsync(CancellationToken token)
    {
        using var timer = new PeriodicTimer(TimeSpan.FromMinutes(15));
        do
        {
            try
            {
                var sites = await database.CallAsync("dbo.usp_WebAlertSites", token);
                foreach (var row in sites[0].Rows)
                    await database.CallAsync("dbo.usp_RefreshOverdueAlerts", token,
                        Param("@ActorUserId", row[1]), Param("@SiteId", row[0]));
            }
            catch (Exception error) when (!token.IsCancellationRequested && error is SqlException or InvalidOperationException)
            {
                logger.LogWarning("Gecikme uyarısı yenilenemedi. Hata türü: {ErrorType}", error.GetType().Name);
            }
        } while (await timer.WaitForNextTickAsync(token));
    }
}
