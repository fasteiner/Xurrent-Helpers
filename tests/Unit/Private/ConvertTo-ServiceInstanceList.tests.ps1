BeforeAll {
    $script:dscModuleName = 'XurrentHelpers'
    Import-Module -Name $script:dscModuleName
}

AfterAll {
    Get-Module -Name $script:dscModuleName -All | Remove-Module -Force
}

Describe 'ConvertTo-ServiceInstanceList' {
    It 'Should return <Expected> for <Name>' -ForEach @(
        @{ Name = 'a single name'; Value = 'inst A'; Expected = @('inst A') }
        @{ Name = 'a cell with LF line breaks'; Value = "inst A`ninst B"; Expected = @('inst A', 'inst B') }
        @{ Name = 'a cell with CRLF line breaks'; Value = "inst A`r`ninst B`r`n"; Expected = @('inst A', 'inst B') }
        @{ Name = 'an array'; Value = @('inst A', ' inst B ', '', "inst C`ninst D"); Expected = @('inst A', 'inst B', 'inst C', 'inst D') }
        @{ Name = 'a name with a comma'; Value = 'inst A, Vienna'; Expected = @('inst A, Vienna') }
    ) {
        $result = @(& (Get-Module $script:dscModuleName) { param($v) ConvertTo-ServiceInstanceList -Value $v } $Value)
        $result | Should -Be $Expected
    }

    It 'Should return nothing for <Name>' -ForEach @(
        @{ Name = 'null'; Value = $null }
        @{ Name = 'an empty string'; Value = '' }
        @{ Name = 'an empty array'; Value = @() }
        @{ Name = 'only line breaks'; Value = "`r`n`n" }
    ) {
        $result = @(& (Get-Module $script:dscModuleName) { param($v) ConvertTo-ServiceInstanceList -Value $v } $Value)
        $result.Count | Should -Be 0
    }
}
