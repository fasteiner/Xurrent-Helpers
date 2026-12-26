function Test-MappingProtection
{
    <#
        .SYNOPSIS
        Tells whether this system can encrypt a pseudonymization mapping for the current account.

        .DESCRIPTION
        Encrypting for the current account uses the Windows Data Protection API (DPAPI). On Linux
        and macOS, ConvertFrom-SecureString succeeds without encrypting anything, so its result
        must not be taken for protection there. Returns $true on Windows only.

        .EXAMPLE
        if (-not (Test-MappingProtection)) { throw 'Encryption is only available on Windows.' }
    #>
    [CmdletBinding()]
    [OutputType([bool])]
    param ()

    [System.Environment]::OSVersion.Platform -eq [System.PlatformID]::Win32NT
}
