BeforeAll {
    $script:dscModuleName = 'XurrentHelpers'
    Import-Module -Name $script:dscModuleName
}

AfterAll {
    Get-Module -Name $script:dscModuleName -All | Remove-Module -Force
}

Describe 'ConvertFrom-ServiceInstanceSetting' {
    It 'Should read <Value>' -ForEach @(
        @{ Value = 'inst A'; Expected = @('inst A') }
        @{ Value = " 'inst A' "; Expected = @('inst A') }
        @{ Value = 'inst A, inst B'; Expected = @('inst A, inst B') }
        @{ Value = "'inst A','inst B'"; Expected = @('inst A', 'inst B') }
        @{ Value = " 'inst A, Vienna' , 'inst B' "; Expected = @('inst A, Vienna', 'inst B') }
        @{ Value = ''; Expected = @('') }
    ) {
        $result = & (Get-Module $script:dscModuleName) { ConvertFrom-ServiceInstanceSetting -Value $args[0] } $Value
        @($result) | Should -Be $Expected
    }

    It 'Should return null for <Value>' -ForEach @(
        @{ Value = '"inst A","inst B"' }
        @{ Value = "'inst A','Ada's inst'" }
        @{ Value = "Ada's inst" }
    ) {
        & (Get-Module $script:dscModuleName) { ConvertFrom-ServiceInstanceSetting -Value $args[0] } $Value | Should -BeNullOrEmpty
    }
}
