function Get-CsvDelimiterProblem
{
    <#
        .SYNOPSIS
        Tells when a CSV file was read with the wrong delimiter.

        .DESCRIPTION
        Read with the wrong delimiter, a CSV file has a single column whose name holds all the
        column names. Returns a text that names the actual delimiter and the way to pass it, or
        nothing when the columns look right.

        .PARAMETER Header
        The column names as read from the file.

        .PARAMETER Delimiter
        The delimiter the file was read with.

        .EXAMPLE
        Get-CsvDelimiterProblem -Header 'Subject;Requested by' -Delimiter ','
    #>
    [CmdletBinding()]
    [OutputType([string])]
    param
    (
        [Parameter(Mandatory = $true)]
        [string[]]
        $Header,

        [Parameter(Mandatory = $true)]
        [char]
        $Delimiter
    )

    if ($Header.Count -ne 1) { return }

    $candidates = @(
        [PSCustomObject]@{ Character = ';'; Name = 'semicolons'; Argument = "';'" }
        [PSCustomObject]@{ Character = "`t"; Name = 'tabs'; Argument = '"`t"' }
        [PSCustomObject]@{ Character = ','; Name = 'commas'; Argument = "','" }
    )
    foreach ($candidate in $candidates)
    {
        if ($candidate.Character -ne [string]$Delimiter -and $Header[0].Contains($candidate.Character))
        {
            return "The file is separated by $($candidate.Name). Use -Delimiter $($candidate.Argument)"
        }
    }
}
