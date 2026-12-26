function Import-PseudonymMapping
{
    <#
        .SYNOPSIS
        Reads a pseudonymization mapping file into lookup tables.

        .DESCRIPTION
        Reads the mapping CSV written by ConvertTo-XurrentPseudonymized (columns Placeholder,
        Type and EncryptedValue; Value instead when it is in clear text) and returns its entries in file order together with two case-sensitive
        lookups: real value to placeholder (ByValue) and placeholder to real value
        (ByPlaceholder). A missing file returns empty lookups, so a new mapping can be started.
        IsProtected tells whether the values in the file were encrypted. An encrypted mapping of
        another Windows account or computer is rejected as a whole, never read in part.
        A file without the Placeholder and value columns, or with a placeholder listed twice,
        is rejected because restoring from it would be ambiguous. Error messages never contain
        real values.

        .PARAMETER Path
        Full file system path of the mapping CSV file to read. The file does not need to exist.

        .EXAMPLE
        $mapping = Import-PseudonymMapping -Path 'C:\Temp\pseudonymization.mapping.csv'
        $mapping.ByPlaceholder['Person-001']
    #>
    [CmdletBinding()]
    [OutputType([PSCustomObject])]
    param
    (
        [Parameter(Mandatory = $true)]
        [string]
        $Path
    )

    $entries = [System.Collections.Generic.List[object]]::new()
    # Ordinal: values that differ only in case are different people or hosts, and restoring
    # must give back the exact original text.
    $byValue = [System.Collections.Generic.Dictionary[string, string]]::new([System.StringComparer]::Ordinal)
    $byPlaceholder = [System.Collections.Generic.Dictionary[string, string]]::new([System.StringComparer]::Ordinal)

    $isProtected = $false

    if (Test-Path -LiteralPath $Path -PathType Leaf)
    {
        $problem = Get-FileEncodingProblem -Path $Path
        if ($problem) { throw "The mapping cannot be read: $Path. $problem" }

        $rows = @(Import-Csv -LiteralPath $Path -Encoding UTF8)
        if ($rows.Count -gt 0)
        {
            $columns = $rows[0].PSObject.Properties.Name
            $isProtected = $columns -contains 'EncryptedValue'
            if ($columns -notcontains 'Placeholder' -or -not ($isProtected -or $columns -contains 'Value'))
            {
                throw "Not a pseudonymization mapping file (columns Placeholder, Type and EncryptedValue or Value expected): $Path"
            }
            # Other systems would turn the encrypted text into garbage instead of failing.
            if ($isProtected -and -not (Test-MappingProtection))
            {
                throw "The mapping is encrypted for a Windows account and can only be read by that account on its computer: $Path. Run the command there."
            }
        }

        foreach ($row in $rows)
        {
            if ([string]::IsNullOrEmpty($row.Placeholder)) { continue }
            if ($byPlaceholder.ContainsKey($row.Placeholder))
            {
                throw "Placeholder '$($row.Placeholder)' is listed more than once in $Path. Keep only the correct line, or use a backup of the file."
            }

            $value = $row.Value
            if ($isProtected)
            {
                try
                {
                    $value = Unprotect-MappingValue -Value $row.EncryptedValue
                }
                catch
                {
                    throw "The mapping cannot be decrypted. It was encrypted by another Windows account or on another computer, or the file is damaged: $Path. Restore with the account and computer that wrote it. To pseudonymize again, choose a new -MappingPath."
                }
            }

            $byPlaceholder[$row.Placeholder] = $value
            if (-not $byValue.ContainsKey($value)) { $byValue[$value] = $row.Placeholder }
            $entries.Add([PSCustomObject]@{ Placeholder = $row.Placeholder; Type = $row.Type; Value = $value })
        }
    }

    [PSCustomObject]@{
        Entries       = $entries
        ByValue       = $byValue
        ByPlaceholder = $byPlaceholder
        IsProtected   = $isProtected
    }
}
