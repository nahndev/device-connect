using System.Text.Json.Serialization;

namespace WindowsCore.Crypto;

// EC public key as a JWK (RFC 7517), coordinates in base64url.
public sealed record PublicJwk(
    [property: JsonPropertyName("kty")] string Kty,
    [property: JsonPropertyName("crv")] string Crv,
    [property: JsonPropertyName("x")] string X,
    [property: JsonPropertyName("y")] string Y);

[JsonSerializable(typeof(PublicJwk))]
internal sealed partial class CryptoJsonContext : JsonSerializerContext;
