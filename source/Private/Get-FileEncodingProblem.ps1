function Get-FileEncodingProblem
{
    <#
        .SYNOPSIS
        Tells when a text file cannot be read as UTF-8 without losing characters.

        .DESCRIPTION
        Read as UTF-8, a file in another encoding (such as the plain CSV format of Excel) loses
        its umlauts and accents, and two different names can become the same text. Returns a
        text that names the reason and the way out, or nothing for valid UTF-8 and for UTF-16
        with a byte-order mark, which is recognized when the file is read.

        .PARAMETER Path
        Full file system path of the file to check.

        .EXAMPLE
        Get-FileEncodingProblem -Path 'C:\Temp\requests.csv'
    #>
    [CmdletBinding()]
    [OutputType([string])]
    param
    (
        [Parameter(Mandatory = $true)]
        [string]
        $Path
    )

    $bytes = [System.IO.File]::ReadAllBytes($Path)
    if ($bytes.Length -ge 2 -and (($bytes[0] -eq 0xFF -and $bytes[1] -eq 0xFE) -or ($bytes[0] -eq 0xFE -and $bytes[1] -eq 0xFF))) { return }

    try
    {
        # The second argument makes invalid bytes an error instead of a replacement character.
        [void][System.Text.UTF8Encoding]::new($false, $true).GetCharCount($bytes)
    }
    catch [System.Text.DecoderFallbackException]
    {
        "The file is not UTF-8, so letters such as umlauts would be lost. Save it as UTF-8 (in Excel: 'CSV UTF-8')"
    }
}
