using System.ComponentModel;
using System.Runtime.InteropServices;
using System.Text;

namespace WindowsCore.Protection;

// Encrypts local data for the current Windows user with DPAPI.
public static unsafe class DataProtection
{
    // Base64 ciphertext of UTF-8 text.
    public static string Protect(string plainText) =>
        Convert.ToBase64String(Transform(Encoding.UTF8.GetBytes(plainText), isProtect: true));

    // Throws FormatException when the input is not base64.
    public static string Unprotect(string protectedBase64) =>
        Encoding.UTF8.GetString(Transform(Convert.FromBase64String(protectedBase64), isProtect: false));

    private static byte[] Transform(byte[] input, bool isProtect)
    {
        fixed (byte* data = input)
        {
            var dataIn = new Crypt32.DataBlob { Size = input.Length, Data = data };
            var dataOut = default(Crypt32.DataBlob);
            var isDone = isProtect
                ? Crypt32.CryptProtectData(&dataIn, IntPtr.Zero, null, IntPtr.Zero, IntPtr.Zero, Crypt32.CryptProtectUiForbidden, &dataOut)
                : Crypt32.CryptUnprotectData(&dataIn, IntPtr.Zero, null, IntPtr.Zero, IntPtr.Zero, Crypt32.CryptProtectUiForbidden, &dataOut);
            if (!isDone) throw new Win32Exception(Marshal.GetLastPInvokeError());
            try
            {
                return new ReadOnlySpan<byte>(dataOut.Data, dataOut.Size).ToArray();
            }
            finally
            {
                Crypt32.LocalFree((IntPtr)dataOut.Data);
            }
        }
    }
}
