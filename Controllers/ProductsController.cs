// BlueGreenApi/Controllers/ProductsController.cs
using Microsoft.AspNetCore.Mvc;

namespace BlueGreenApi.Controllers;

[ApiController]
[Route("api/[controller]")]
public class ProductsController : ControllerBase
{
    [HttpGet]
    public IActionResult Get()
    {
        var products = new[] {
            new { Id=1, Name="Widget A", Price=9.99 },
            new { Id=2, Name="Widget B", Price=19.99 }
        };
        return Ok(products);
    }

    [HttpGet("{id}")]
    public IActionResult GetById(int id)
    {
        return Ok(new { Id=id, Name=$"Widget {id}", Price=id*9.99 });
    }
}
