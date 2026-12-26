function ConvertTo-ServiceInstanceList
{
    <#
        .SYNOPSIS
        Splits service instance values into one entry per service instance.

        .DESCRIPTION
        The Xurrent CSV export separates several service instances in one cell by line breaks.
        Returns every instance of the given values as a separate, trimmed string and skips
        empty lines. Accepts a single cell value as well as an array of names.

        .PARAMETER Value
        The cell value or the array of service instance names to split.

        .EXAMPLE
        ConvertTo-ServiceInstanceList -Value "instance A`ninstance B"
    #>
    [CmdletBinding()]
    [OutputType([string])]
    param
    (
        [Parameter()]
        [AllowNull()]
        [AllowEmptyString()]
        [AllowEmptyCollection()]
        [string[]]
        $Value
    )

    process
    {
        foreach ($entry in $Value)
        {
            foreach ($line in ($entry -split '\r\n|\r|\n'))
            {
                $name = $line.Trim()
                if ($name) { $name }
            }
        }
    }
}
