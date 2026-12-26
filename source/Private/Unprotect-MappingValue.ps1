function Unprotect-MappingValue
{
    <#
        .SYNOPSIS
        Decrypts a value of a pseudonymization mapping encrypted by the current Windows account.

        .DESCRIPTION
        Returns the real value for a text written by Protect-MappingValue. Throws when the value
        was encrypted by another account or on another computer, or when it is damaged. An empty
        value stays empty.

        .PARAMETER Value
        The encrypted value to decrypt.

        .EXAMPLE
        Unprotect-MappingValue -Value $row.EncryptedValue
    #>
    [CmdletBinding()]
    [OutputType([string])]
    param
    (
        [Parameter(Mandatory = $true)]
        [AllowEmptyString()]
        [string]
        $Value
    )

    if ($Value -eq '') { return '' }
    [System.Net.NetworkCredential]::new('', (ConvertTo-SecureString -String $Value -ErrorAction Stop)).Password
}
