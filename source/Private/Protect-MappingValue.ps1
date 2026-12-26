function Protect-MappingValue
{
    <#
        .SYNOPSIS
        Encrypts a real value of a pseudonymization mapping for the current Windows account.

        .DESCRIPTION
        Returns the value encrypted with the Windows Data Protection API (DPAPI) through
        ConvertFrom-SecureString, so only the same account on the same computer can read it.
        Call it only when Test-MappingProtection returns $true: other systems do not encrypt.
        An empty value stays empty. A SecureString holds 65,536 characters at most, so a longer
        value is encrypted in parts, joined with dots.

        .PARAMETER Value
        The real value to encrypt.

        .EXAMPLE
        Protect-MappingValue -Value 'Ada Example'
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
    # NetworkCredential turns text into a SecureString and back without ConvertTo-SecureString -AsPlainText.
    $partLength = 32768
    $parts = for ($start = 0; $start -lt $Value.Length; $start += $partLength)
    {
        $part = $Value.Substring($start, [System.Math]::Min($partLength, $Value.Length - $start))
        [System.Net.NetworkCredential]::new('', $part).SecurePassword | ConvertFrom-SecureString -ErrorAction Stop
    }
    $parts -join '.'
}
