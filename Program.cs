// BlueGreenApi/Program.cs
var builder = WebApplication.CreateBuilder(args);
builder.Services.AddControllers();
builder.Services.AddEndpointsApiExplorer();
builder.Services.AddSwaggerGen();
builder.Services.AddHealthChecks();

var app = builder.Build();

app.MapHealthChecks("/health");

app.MapGet("/version", () => new {
    version     = "2.0.0",
    color       = Environment.GetEnvironmentVariable("APP_COLOR") ?? "Unknown",
    environment = Environment.GetEnvironmentVariable("ASPNETCORE_ENVIRONMENT"),
    port        = Environment.GetEnvironmentVariable("ASPNETCORE_URLS"),
    deployedAt  = DateTime.UtcNow.ToString("o"),
    instance    = Environment.MachineName
});

app.UseSwagger();
app.UseSwaggerUI();
app.UseAuthorization();
app.MapControllers();

app.Run();
