function ConvertTo-XurrentPseudonymized
{
    <#
        .SYNOPSIS
        Replaces the values of selected columns in Xurrent CSV exports with consistent placeholders.

        .DESCRIPTION
        Prepares Xurrent CSV exports for analysis without real names, e-mail addresses or IP
        addresses. Every non-empty value in the selected columns is replaced with a placeholder
        such as Person-001, user001@example.invalid, 198.18.0.1 or Text-001. The same real value
        always gets the same placeholder: in every selected column, in every file of the call,
        and across calls that use the same mapping file.

        The pseudonymized CSV is written to a new file; the original export is not changed.
        Column order, the values of all other columns and multi-line quoted fields stay as they
        are. Free text in the other columns is not scanned for personal data.

        The mapping (placeholder -> real value) is written to a separate CSV file with the
        columns Placeholder, Type and EncryptedValue. The real values are encrypted with the
        Windows Data Protection API (DPAPI): only the Windows account that wrote the mapping can
        read it, on the same computer. Linux and macOS cannot encrypt it, so nothing is written
        there unless AllowUnprotectedMapping is set. An existing mapping file is extended, never
        overwritten: its placeholders are reused and new ones continue its numbering. A
        mapping in clear text is read as well and written back encrypted. Keep the mapping
        local and out of any repository; the default
        name ends in .mapping.csv, which a single .gitignore pattern covers.
        ConvertFrom-XurrentPseudonymized uses the mapping to translate analysis results back.

        All files are written as UTF-8 without a byte-order mark (BOM), like the files Xurrent
        accepts for import.

        .PARAMETER Path
        One or more CSV export files to pseudonymize. Accepts pipeline input, including the
        output of Get-ChildItem. Relative paths are resolved against the current location;
        missing files are reported as warnings and skipped. Files that are not UTF-8 and files
        named *.pseudonymized.csv (the output of an earlier run) are skipped as well.

        .PARAMETER Column
        Names of the columns whose values are replaced, for example 'Requested by'. Columns
        named in ColumnType are included as well. Column names are matched case-insensitively;
        a column that a file does not have is reported as a warning and in MissingColumns. A
        file with none of the columns is skipped: nothing is written for it.

        .PARAMETER ColumnType
        Placeholder type per column, as a hashtable of column name to Name, Email, IP or Text:
        Name gives Person-001, Email gives user001@example.invalid, IP gives 198.18.0.1 and Text
        gives Text-001. Columns without an entry use Text. IP placeholders come from
        198.18.0.0/15, which is reserved for benchmarking, so they never match a real address.

        .PARAMETER MappingPath
        Mapping file to read and extend. Defaults to pseudonymization.mapping.csv in the folder
        of the first output file. When the file exists, its entries are kept and new entries are
        appended; it is only written when at least one output file is written.

        .PARAMETER AllowUnprotectedMapping
        Write the mapping with the real values in clear text where it cannot be encrypted (Linux
        and macOS). On Windows the mapping is always encrypted and this switch has no effect.

        .PARAMETER OutputPath
        File or folder for the pseudonymized CSV. Defaults to <name>.pseudonymized.csv next to
        each input file. A folder (an existing one, or a path ending with a directory separator)
        receives <name>.pseudonymized.csv for each input; a file path is only allowed for a
        single input file and must differ from it. Two inputs with the same name cannot go to
        one folder in one call.

        .PARAMETER Delimiter
        Character that separates the columns in the input files, by default a comma. Use ';' for
        files saved by Excel with German regional settings. The output uses the same character.

        .OUTPUTS
        [PSCustomObject] One object per input file with Path, OutputPath, MappingPath, Rows,
        Replaced (number of replaced values), Status, MissingColumns and Reason. Status is
        Pseudonymized, PartlyPseudonymized (written, but MissingColumns were not found, so check
        the file for real values), Skipped (nothing written, see Reason) or NoRows.

        .EXAMPLE
        ConvertTo-XurrentPseudonymized -Path .\requests.csv -ColumnType @{ 'Requested by' = 'Name'; 'Requested for' = 'Name' }

        Writes requests.pseudonymized.csv and pseudonymization.mapping.csv next to requests.csv.

        .EXAMPLE
        Get-ChildItem .\Exports -Filter '*.csv' |
            ConvertTo-XurrentPseudonymized -Column 'Organization' -ColumnType @{ 'Primary email' = 'Email'; 'IP address' = 'IP' } -OutputPath .\Pseudonymized\ -MappingPath ..\Local\exports.mapping.csv

        Pseudonymizes several exports with one shared mapping kept outside the working folder.

        .EXAMPLE
        ConvertTo-XurrentPseudonymized -Path .\people.csv -ColumnType @{ Name = 'Name' } -WhatIf

        Shows which files would be written without writing anything.
    #>
    [CmdletBinding(SupportsShouldProcess = $true)]
    [OutputType([PSCustomObject])]
    param
    (
        [Parameter(Mandatory = $true, Position = 0, ValueFromPipeline = $true, ValueFromPipelineByPropertyName = $true)]
        [Alias('FullName')]
        [string[]]
        $Path,

        [Parameter()]
        [string[]]
        $Column = @(),

        [Parameter()]
        [hashtable]
        $ColumnType = @{},

        [Parameter()]
        [string]
        $MappingPath,

        [Parameter()]
        [string]
        $OutputPath,

        [Parameter()]
        [char]
        $Delimiter = ',',

        [Parameter()]
        [switch]
        $AllowUnprotectedMapping
    )

    begin
    {
        $validTypes = 'Name', 'Email', 'IP', 'Text'
        $typeOf = @{}
        foreach ($key in $ColumnType.Keys)
        {
            $type = $validTypes | Where-Object { $_ -eq $ColumnType[$key] }
            if (-not $type)
            {
                throw "Unknown ColumnType '$($ColumnType[$key])' for column '$key'. Allowed: $($validTypes -join ', ')."
            }
            $typeOf[$key] = $type
        }

        # Case-insensitive, so a column named twice (e.g. in -Column and -ColumnType) is replaced
        # once; a second pass would pseudonymize its placeholders.
        $selected = [System.Collections.Generic.HashSet[string]]::new([System.StringComparer]::OrdinalIgnoreCase)
        foreach ($name in @($Column) + @($ColumnType.Keys)) { [void]$selected.Add($name) }
        if ($selected.Count -eq 0)
        {
            throw 'Name the columns to pseudonymize with -Column or -ColumnType.'
        }

        $files = [System.Collections.Generic.List[string]]::new()
    }

    process
    {
        foreach ($name in $Path)
        {
            # Resolves relative paths against the current location and PS drives (e.g. TestDrive:)
            # to file system paths, which the .NET file APIs below need.
            $fullPath = $PSCmdlet.GetUnresolvedProviderPathFromPSPath($name)
            if (Test-Path -LiteralPath $fullPath -PathType Leaf)
            {
                if (-not $files.Contains($fullPath)) { $files.Add($fullPath) }
            }
            else
            {
                Write-Warning "File not found: $fullPath, skipped"
            }
        }
    }

    end
    {
        if ($files.Count -eq 0) { return }

        $outputFolder = $null
        if ($OutputPath)
        {
            $resolvedOutput = $PSCmdlet.GetUnresolvedProviderPathFromPSPath($OutputPath)
            if ((Test-Path -LiteralPath $resolvedOutput -PathType Container) -or
                $OutputPath.EndsWith([System.IO.Path]::DirectorySeparatorChar) -or
                $OutputPath.EndsWith([System.IO.Path]::AltDirectorySeparatorChar))
            {
                $outputFolder = $resolvedOutput
            }
            elseif ($files.Count -gt 1)
            {
                throw 'OutputPath names a single file, but more than one input file was given. Pass a folder instead.'
            }
        }

        $targets = @(foreach ($file in $files)
            {
                $fileName = [System.IO.Path]::GetFileNameWithoutExtension($file) + '.pseudonymized.csv'
                $target = if ($outputFolder) { [System.IO.Path]::Combine($outputFolder, $fileName) }
                elseif ($OutputPath) { $resolvedOutput }
                else { [System.IO.Path]::Combine([System.IO.Path]::GetDirectoryName($file), $fileName) }

                if ($target -eq $file) { throw "OutputPath must not be the input file: $file" }
                [PSCustomObject]@{ Path = $file; OutputPath = $target; Rows = $null; Replaced = 0; Status = 'NoRows'; MissingColumns = @(); Reason = '' }
            })
        Assert-UniqueOutputPath -Target $targets

        $resolvedMapping = if ($MappingPath) { $PSCmdlet.GetUnresolvedProviderPathFromPSPath($MappingPath) }
        else { [System.IO.Path]::Combine([System.IO.Path]::GetDirectoryName($targets[0].OutputPath), 'pseudonymization.mapping.csv') }
        if ($targets.Path -contains $resolvedMapping -or $targets.OutputPath -contains $resolvedMapping)
        {
            throw "MappingPath must not be an input or output file: $resolvedMapping"
        }

        $mapping = Import-PseudonymMapping -Path $resolvedMapping
        $savedCount = $mapping.Entries.Count
        # A mapping in clear text is encrypted with the next write, also without new entries.
        $encryptExisting = $savedCount -gt 0 -and -not $mapping.IsProtected -and (Test-MappingProtection)
        $nextNumber = @{ Name = 1; Email = 1; IP = 1; Text = 1 }

        foreach ($target in $targets)
        {
            $target.Reason = if ($target.Path -like '*.pseudonymized.csv')
            {
                # A second run over the same folder would enter placeholders as real values.
                'The name says that it is pseudonymized already. Rename the file to pseudonymize it again'
            }
            else { Get-FileEncodingProblem -Path $target.Path }
            if ($target.Reason)
            {
                $target.Status = 'Skipped'
                Write-Warning "Nothing written for $($target.Path): $($target.Reason)"
                continue
            }

            $rows = @(Import-Csv -LiteralPath $target.Path -Encoding UTF8 -Delimiter $Delimiter)
            if ($rows.Count -eq 0)
            {
                $target.Reason = 'The file has no rows'
                Write-Warning "No rows to pseudonymize in $($target.Path)"
                continue
            }

            $headers = @($rows[0].PSObject.Properties.Name)
            $target.MissingColumns = @($selected | Where-Object { $headers -notcontains $_ })
            if ($target.MissingColumns.Count -eq $selected.Count)
            {
                # Written unchanged, the file would pass for pseudonymized with every real value in it.
                $target.Status = 'Skipped'
                $target.Reason = Get-CsvDelimiterProblem -Header $headers -Delimiter $Delimiter
                if (-not $target.Reason)
                {
                    $target.Reason = "None of the columns was found. The file has: '$($headers -join "', '")'"
                }
                Write-Warning "Nothing written for $($target.Path): $($target.Reason)"
                continue
            }
            foreach ($name in $target.MissingColumns)
            {
                Write-Warning "Column '$name' not found in $($target.Path). The file is written, but nothing was replaced for this column: it may still contain real values. The file has: '$($headers -join "', '")'"
            }

            $replaced = 0
            foreach ($row in $rows)
            {
                foreach ($header in $headers)
                {
                    if (-not $selected.Contains($header)) { continue }

                    $value = $row.$header
                    if ([string]::IsNullOrEmpty($value)) { continue }

                    $placeholder = $null
                    if (-not $mapping.ByValue.TryGetValue($value, [ref] $placeholder))
                    {
                        $type = if ($typeOf.ContainsKey($header)) { $typeOf[$header] } else { 'Text' }

                        # Skip numbers already taken in the mapping, so placeholders stay unique
                        # when an existing mapping is extended.
                        do
                        {
                            $number = $nextNumber[$type]
                            $nextNumber[$type]++
                            $placeholder = switch ($type)
                            {
                                'Name' { 'Person-{0:D3}' -f $number }
                                'Email' { 'user{0:D3}@example.invalid' -f $number }
                                'IP'
                                {
                                    if ($number -gt 131070) { throw 'No IP placeholders left in 198.18.0.0/15.' }
                                    $address = 3323068416 + $number # 198.18.0.0 + number
                                    '{0}.{1}.{2}.{3}' -f ($address -shr 24), (($address -shr 16) -band 255), (($address -shr 8) -band 255), ($address -band 255)
                                }
                                default { 'Text-{0:D3}' -f $number }
                            }
                        } while ($mapping.ByPlaceholder.ContainsKey($placeholder))

                        $mapping.ByValue[$value] = $placeholder
                        $mapping.ByPlaceholder[$placeholder] = $value
                        $mapping.Entries.Add([PSCustomObject]@{ Placeholder = $placeholder; Type = $type; Value = $value })
                    }

                    $row.$header = $placeholder
                    $replaced++
                }
            }

            $target.Rows = $rows
            $target.Replaced = $replaced
        }

        $utf8NoBom = [System.Text.UTF8Encoding]::new($false)
        foreach ($target in $targets)
        {
            if ($null -ne $target.Rows)
            {
                $target.Status = 'Skipped'
                $target.Reason = 'Not written (-WhatIf, or declined)'
                if ($PSCmdlet.ShouldProcess($target.OutputPath, "Write pseudonymized CSV (mapping: $resolvedMapping)"))
                {
                    # The mapping is saved before the first output file, so no file with
                    # placeholders exists that the mapping cannot translate back.
                    if ($mapping.Entries.Count -gt $savedCount -or $encryptExisting)
                    {
                        Export-PseudonymMapping -Path $resolvedMapping -Entry $mapping.Entries -AllowUnprotected:$AllowUnprotectedMapping
                        $encryptExisting = $false
                        $savedCount = $mapping.Entries.Count
                    }

                    # BOM-less UTF-8, as Xurrent rejects a leading BOM and Windows PowerShell 5.1
                    # has no BOM-less option for Export-Csv -Encoding.
                    [void][System.IO.Directory]::CreateDirectory([System.IO.Path]::GetDirectoryName($target.OutputPath))
                    $csvLines = $target.Rows | ConvertTo-Csv -NoTypeInformation -Delimiter $Delimiter
                    [System.IO.File]::WriteAllLines($target.OutputPath, $csvLines, $utf8NoBom)
                    $target.Status = if ($target.MissingColumns.Count -gt 0) { 'PartlyPseudonymized' } else { 'Pseudonymized' }
                    $target.Reason = ''
                }
            }

            [PSCustomObject]@{
                Path           = $target.Path
                OutputPath     = $target.OutputPath
                MappingPath    = $resolvedMapping
                Rows           = if ($null -ne $target.Rows) { $target.Rows.Count } else { 0 }
                Replaced       = $target.Replaced
                Status         = $target.Status
                MissingColumns = $target.MissingColumns
                Reason         = $target.Reason
            }
        }
    }
}
