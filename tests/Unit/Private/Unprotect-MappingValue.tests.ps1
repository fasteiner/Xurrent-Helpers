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

Describe 'Unprotect-MappingValue' {
    It 'Should return the exact value given to Protect-MappingValue: <Name>' -ForEach @(
        @{ Name = 'plain text'; Value = 'Ada Example' }
        @{ Name = 'commas, quotes and line breaks'; Value = "Example, `"Ada`"`r`nsecond line" }
        @{ Name = 'non-ASCII characters'; Value = "J$([char]0x00F6)rg $([char]0x0141)" }
        @{ Name = 'an empty value'; Value = '' }
        @{ Name = '70,000 characters'; Value = 'x' * 70000 }
        @{ Name = 'a character pair across two parts'; Value = ('x' * 32767) + [char]::ConvertFromUtf32(0x1F600) + 'y' }
    ) {
        & (Get-Module $script:dscModuleName) { Unprotect-MappingValue -Value (Protect-MappingValue -Value $args[0]) } $Value | Should -BeExactly $Value
    }

    It 'Should throw for a damaged value' {
        { & (Get-Module $script:dscModuleName) { Unprotect-MappingValue -Value 'not encrypted' } } | Should -Throw
    }

    It 'Should throw for a value encrypted by another account' -Skip:(-not $script:onWindows) {
        # A DPAPI blob whose master key does not exist for this account.
        $blob = '01000000d08c9ddf0115d1118c7a00c04fc297eb01000000' + ('ab' * 16) + ('00' * 100)
        { & (Get-Module $script:dscModuleName) { Unprotect-MappingValue -Value $args[0] } $blob } | Should -Throw
    }
}
