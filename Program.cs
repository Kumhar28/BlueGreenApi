// BlueGreenApi/Program.cs
var builder = WebApplication.CreateBuilder(args);

builder.Services.AddControllers();
builder.Services.AddEndpointsApiExplorer();
builder.Services.AddSwaggerGen();

// Register health checks
builder.Services.AddHealthChecks();

var app = builder.Build();

// Health check endpoint — CodeDeploy uses this
app.MapHealthChecks("/health");

// Version endpoint — shows which environment is serving
app.MapGet("/version", () => new {
    version = "1.0.0",
    environment = Environment.GetEnvironmentVariable("ASPNETCORE_ENVIRONMENT") ?? "Production",
    deployedAt = DateTime.UtcNow.ToString("o"),
    instance = Environment.MachineName
});

app.UseSwagger();
app.UseSwaggerUI();
app.UseAuthorization();
app.MapControllers();

app.Run("http://0.0.0.0:5000");
