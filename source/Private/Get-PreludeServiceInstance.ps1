function Get-PreludeServiceInstance
{
    <#
        .SYNOPSIS
        Reads the service instances from the metadata lines of a Markdown knowledge article.

        .DESCRIPTION
        Returns every service instance listed under **Service Instances:** as a separate string.
        Two layouts are read: a Markdown list below an empty **Service Instances:** line, and the
        layout written up to version 0.8.0, with the first instance on the line itself and one
        more on each following line. A list ends at the first line that is neither empty nor a
        list item, the other layout at an empty line or the next metadata line.

        .PARAMETER Prelude
        The part of the Markdown document before the first ## heading.

        .EXAMPLE
        Get-PreludeServiceInstance -Prelude $prelude
    #>
    [CmdletBinding()]
    [OutputType([string])]
    param
    (
        [Parameter(Mandatory = $true)]
        [AllowEmptyString()]
        [string]
        $Prelude
    )

    process
    {
        if ($Prelude -notmatch '(?ms)^\*\*Service Instances:\*\*[ \t]*([^\r\n]*)(.*)\z') { return }
        $first = $Matches[1].Trim()
        # The rest starts with the line break that ends the **Service Instances:** line.
        $lines = @(($Matches[2] -split '\r?\n') | Select-Object -Skip 1)

        if ($first)
        {
            $first
            foreach ($line in $lines)
            {
                if ($line -notmatch '\S' -or $line -match '^\*\*[^*]+:\*\*') { return }
                # A list below a filled line was added by hand: its marker is not part of the name.
                $line.Trim() -replace '^[-*+][ \t]+', ''
            }
            return
        }

        foreach ($line in $lines)
        {
            if ($line -match '^\s*[-*+][ \t]+(.*\S)')
            {
                $Matches[1]
            }
            # Markdown formatters put empty lines before the list and between its items.
            elseif ($line -match '\S') { return }
        }
    }
}
