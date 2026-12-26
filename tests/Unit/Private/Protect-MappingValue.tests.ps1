BeforeDiscovery {
    $script:onWindows = [System.Environment]::OSVersion.Platform -eq 'Win32NT'
}

BeforeAll {
    $script:dscModuleName = 'XurrentHelpers'
    Import-Module -Name $script:dscModuleName
}

AfterAll {
    Get-Module -Name $script:dscModuleName -All | Remove-Module -Force
}

Describe 'Protect-MappingValue' {
    It 'Should keep an empty value empty' {
        & (Get-Module $script:dscModuleName) { Protect-MappingValue -Value '' } | Should -BeExactly ''
    }

    It 'Should return a text without the real value' {
        $result = & (Get-Module $script:dscModuleName) { Protect-MappingValue -Value 'Ada Example' }
        $result | Should -Not -BeNullOrEmpty
        # Case-sensitive: the encrypted text is hexadecimal and may contain 'ada' by chance.
        $result | Should -Not -MatchExactly 'Ada'
    }

    # ConvertFrom-SecureString only encodes elsewhere, which this test would find.
    It 'Should encrypt, not only encode the value' -Skip:(-not $script:onWindows) {
        $result = & (Get-Module $script:dscModuleName) { Protect-MappingValue -Value 'Ada Example' }
        $encoded = -join ([System.Text.Encoding]::Unicode.GetBytes('Ada Example') | ForEach-Object { $_.ToString('x2') })
        $result | Should -Not -Match $encoded
        $result | Should -Match '^01000000d08c9ddf' -Because 'every DPAPI blob starts with this version and provider'
    }
}
