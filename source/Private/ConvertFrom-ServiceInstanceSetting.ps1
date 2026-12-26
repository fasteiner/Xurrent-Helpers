function ConvertFrom-ServiceInstanceSetting
{
    <#
        .SYNOPSIS
        Reads the service instance names from the SERVICE_INSTANCES value of a .env file.

        .DESCRIPTION
        Returns the names of a value such as 'name A','name B', or the single name of a value
        with or without single quotes; a comma in an unquoted value belongs to the name.
        Returns $null when the value cannot be read, for example several names in double quotes
        or a name with an apostrophe.

        .PARAMETER Value
        The text after the equals sign in the .env file.

        .EXAMPLE
        ConvertFrom-ServiceInstanceSetting -Value "'instance A','instance B'"
    #>
    [CmdletBinding()]
    [OutputType([string[]])]
    param
    (
        [Parameter(Mandatory = $true)]
        [AllowEmptyString()]
        [string]
        $Value
    )

    $text = $Value.Trim()
    if ($text -match "^'[^']*'(?:\s*,\s*'[^']*')+$")
    {
        return [string[]]@([regex]::Matches($text, "'([^']*)'") | ForEach-Object { $_.Groups[1].Value })
    }
    if ($text -match '^"[^"]*"(?:\s*,\s*"[^"]*")+$') { return $null }
    if ($text -match "^'?([^']*)'?$") { return [string[]]@($Matches[1].Trim()) }
    return $null
}
