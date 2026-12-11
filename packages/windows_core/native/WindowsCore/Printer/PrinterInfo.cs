using System.Text.Json.Serialization;

namespace WindowsCore.Printer;

// One installed printer, as listed by wc_list_printers.
public sealed record PrinterInfo(
    [property: JsonPropertyName("id")] string Id,
    [property: JsonPropertyName("name")] string Name,
    [property: JsonPropertyName("status")] string Status,
    [property: JsonPropertyName("isDefault")] bool IsDefault);

[JsonSerializable(typeof(List<PrinterInfo>))]
internal sealed partial class PrinterJsonContext : JsonSerializerContext;
