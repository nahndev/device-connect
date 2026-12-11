using System.Runtime.InteropServices;

namespace WindowsCore.Common;

// Runs an export body: no exception crosses the ABI. NativeException gives its code,
// any other exception the area's fallback code.
public static unsafe class NativeCall
{
    public static int Run(Action call, int fallbackError)
    {
        try
        {
            call();
            return NativeErrors.Success;
        }
        catch (NativeException error)
        {
            return error.Code;
        }
        catch
        {
            return fallbackError;
        }
    }

    // Sets *output to a UTF-8 string released with wc_free, only on success.
    public static int ReturnString(IntPtr* output, Func<string> call, int fallbackError)
    {
        if (output == null) return NativeErrors.InvalidArgument;
        *output = IntPtr.Zero;
        var result = IntPtr.Zero;
        var code = Run(() => result = Marshal.StringToCoTaskMemUTF8(call()), fallbackError);
        *output = result;
        return code;
    }

    // UTF-8 argument; throws InvalidArgument when null (or empty unless allowed).
    public static string Text(IntPtr value, bool isEmptyAllowed = false)
    {
        var text = Marshal.PtrToStringUTF8(value);
        if (text is null || (!isEmptyAllowed && text.Length == 0))
            throw new NativeException(NativeErrors.InvalidArgument, "Missing argument");
        return text;
    }
}
