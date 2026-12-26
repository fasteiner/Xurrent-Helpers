function Export-PseudonymMapping
{
    <#
        .SYNOPSIS
        Writes a pseudonymization mapping file, encrypted for the current Windows account.

        .DESCRIPTION
        Writes the entries as CSV (UTF-8 without BOM). On Windows, the real values are encrypted
        for the current account (columns Placeholder, Type and EncryptedValue). Other systems
        cannot do that: there the function throws and writes nothing, unless AllowUnprotected is
        set, which writes the values in clear text (columns Placeholder, Type and Value) with a
        warning. The file is written next to the target and swapped in, so an interrupted write
        never truncates an existing mapping that earlier exports depend on.

        .PARAMETER Path
        Full file system path of the mapping file to write. A missing folder is created.

        .PARAMETER Entry
        The mapping entries to write, with the properties Placeholder, Type and Value.

        .PARAMETER AllowUnprotected
        Write the real values in clear text when this system cannot encrypt them.

        .EXAMPLE
        Export-PseudonymMapping -Path 'C:\Temp\pseudonymization.mapping.csv' -Entry $mapping.Entries
    #>
    [CmdletBinding()]
    param
    (
        [Parameter(Mandatory = $true)]
        [string]
        $Path,

        [Parameter(Mandatory = $true)]
        [object[]]
        $Entry,

        [Parameter()]
        [switch]
        $AllowUnprotected
    )

    if (Test-MappingProtection)
    {
        $rows = foreach ($item in $Entry)
        {
            [PSCustomObject]@{ Placeholder = $item.Placeholder; Type = $item.Type; EncryptedValue = Protect-MappingValue -Value $item.Value }
        }
    }
    elseif ($AllowUnprotected)
    {
        Write-Warning "The mapping is written in clear text, because it can only be encrypted on Windows. Everyone who can read the file sees the real values: $Path"
        $rows = $Entry | Select-Object -Property Placeholder, Type, Value
    }
    else
    {
        throw "The mapping holds the real values and can only be encrypted on Windows, so nothing was written. Use -AllowUnprotectedMapping to write it in clear text: $Path"
    }

    [void][System.IO.Directory]::CreateDirectory([System.IO.Path]::GetDirectoryName($Path))
    $temporaryPath = "$Path.tmp"
    [System.IO.File]::WriteAllLines($temporaryPath, [string[]]@($rows | ConvertTo-Csv -NoTypeInformation), [System.Text.UTF8Encoding]::new($false))
    if ([System.IO.File]::Exists($Path))
    {
        [System.IO.File]::Replace($temporaryPath, $Path, [NullString]::Value)
    }
    else
    {
        [System.IO.File]::Move($temporaryPath, $Path)
    }
}
