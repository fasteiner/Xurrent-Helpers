BeforeAll {
    $script:dscModuleName = 'XurrentHelpers'
    Import-Module -Name $script:dscModuleName

    function Get-Problem
    {
        param ([byte[]] $Byte)
        $path = Join-Path $TestDrive "$([System.Guid]::NewGuid()).csv"
        [System.IO.File]::WriteAllBytes($path, $Byte)
        & (Get-Module $script:dscModuleName) { Get-FileEncodingProblem -Path $args[0] } $path
    }
}

AfterAll {
    Get-Module -Name $script:dscModuleName -All | Remove-Module -Force
}

Describe 'Get-FileEncodingProblem' {
    It 'Should accept <Name>' -ForEach @(
        @{ Name = 'an empty file'; Byte = @() }
        @{ Name = 'ASCII'; Byte = 0x41, 0x0A }
        @{ Name = 'UTF-8 with an umlaut'; Byte = 0x4D, 0xC3, 0xBC }
        @{ Name = 'UTF-8 with BOM'; Byte = 0xEF, 0xBB, 0xBF, 0xC3, 0xBC }
        @{ Name = 'UTF-16 with BOM'; Byte = 0xFF, 0xFE, 0xFC, 0x00 }
    ) {
        Get-Problem -Byte $Byte | Should -BeNullOrEmpty
    }

    It 'Should name the way out for Windows-1252' {
        Get-Problem -Byte 0x4D, 0xFC, 0x6C | Should -Match "not UTF-8.*in Excel: 'CSV UTF-8'"
    }
}
