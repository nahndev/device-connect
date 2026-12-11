namespace WindowsCore.Common;

// Failure with a known NativeErrors code, returned as is by NativeCall.
public sealed class NativeException(int code, string message) : Exception(message)
{
    public int Code { get; } = code;
}
