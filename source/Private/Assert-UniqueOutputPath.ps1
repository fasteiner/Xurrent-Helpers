function Assert-UniqueOutputPath
{
    <#
        .SYNOPSIS
        Throws when two input files would be written to the same output file.

        .DESCRIPTION
        Input files of the same name from different folders get the same name in one output
        folder, and the second would overwrite the first. Throws before anything is written and
        names both input files.

        .PARAMETER Target
        The planned files, with the properties Path (input) and OutputPath.

        .EXAMPLE
        Assert-UniqueOutputPath -Target $targets
    #>
    [CmdletBinding()]
    param
    (
        [Parameter(Mandatory = $true)]
        [object[]]
        $Target
    )

    $comparer = if ([System.Environment]::OSVersion.Platform -eq 'Win32NT') { [System.StringComparer]::OrdinalIgnoreCase } else { [System.StringComparer]::Ordinal }
    $inputOf = [System.Collections.Generic.Dictionary[string, string]]::new($comparer)
    foreach ($item in $Target)
    {
        if ($inputOf.ContainsKey($item.OutputPath))
        {
            throw "Nothing was written: '$($inputOf[$item.OutputPath])' and '$($item.Path)' would both be written to $($item.OutputPath). Run them separately, each with its own -OutputPath."
        }
        $inputOf[$item.OutputPath] = $item.Path
    }
}
