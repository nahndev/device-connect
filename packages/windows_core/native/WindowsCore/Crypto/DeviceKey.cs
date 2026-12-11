using System.Buffers.Text;
using System.Security.Cryptography;
using System.Text;
using System.Text.Json;
using WindowsCore.Common;

namespace WindowsCore.Crypto;

// Non-exportable ECDSA P-256 device key in CNG, TPM first, then the software provider.
public static class DeviceKey
{
    private static readonly CngProvider PlatformProvider = new("Microsoft Platform Crypto Provider");
    private static readonly CngProvider SoftwareProvider = CngProvider.MicrosoftSoftwareKeyStorageProvider;

    // Creates the key if missing; true when it is in the TPM.
    public static bool Ensure(string keyName)
    {
        if (Exists(keyName, PlatformProvider)) return true;
        if (Exists(keyName, SoftwareProvider)) return false;
        try
        {
            Create(keyName, PlatformProvider).Dispose();
            return true;
        }
        catch (CryptographicException)
        {
            Create(keyName, SoftwareProvider).Dispose();
            return false;
        }
    }

    public static string PublicJwk(string keyName)
    {
        using var key = Open(keyName);
        using var ecdsa = new ECDsaCng(key);
        var point = ecdsa.ExportParameters(includePrivateParameters: false).Q;
        var jwk = new PublicJwk("EC", "P-256", Base64Url.EncodeToString(point.X), Base64Url.EncodeToString(point.Y));
        return JsonSerializer.Serialize(jwk, CryptoJsonContext.Default.PublicJwk);
    }

    // ES256: SHA-256 then ECDSA, signature as r||s (IEEE P1363), base64url.
    public static string Sign(string keyName, string data)
    {
        using var key = Open(keyName);
        using var ecdsa = new ECDsaCng(key);
        var signature = ecdsa.SignData(Encoding.UTF8.GetBytes(data), HashAlgorithmName.SHA256);
        return Base64Url.EncodeToString(signature);
    }

    public static void Delete(string keyName)
    {
        foreach (var provider in new[] { PlatformProvider, SoftwareProvider })
        {
            if (!Exists(keyName, provider)) continue;
            using var key = CngKey.Open(keyName, provider);
            key.Delete();
        }
    }

    private static CngKey Create(string keyName, CngProvider provider) =>
        CngKey.Create(CngAlgorithm.ECDsaP256, keyName, new CngKeyCreationParameters
        {
            Provider = provider,
            ExportPolicy = CngExportPolicies.None,
            KeyUsage = CngKeyUsages.Signing,
            KeyCreationOptions = CngKeyCreationOptions.None,
        });

    private static CngKey Open(string keyName)
    {
        if (Exists(keyName, PlatformProvider)) return CngKey.Open(keyName, PlatformProvider);
        if (Exists(keyName, SoftwareProvider)) return CngKey.Open(keyName, SoftwareProvider);
        throw new NativeException(NativeErrors.KeyNotFound, "Device key not found");
    }

    private static bool Exists(string keyName, CngProvider provider)
    {
        try
        {
            return CngKey.Exists(keyName, provider);
        }
        catch (CryptographicException)
        {
            // Provider unavailable, e.g. no TPM.
            return false;
        }
    }
}
