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

Describe 'Test-MappingProtection' {
    It 'Should be true on Windows' -Skip:(-not $script:onWindows) {
        & (Get-Module $script:dscModuleName) { Test-MappingProtection } | Should -BeTrue
    }

    It 'Should be false on Linux and macOS' -Skip:$script:onWindows {
        & (Get-Module $script:dscModuleName) { Test-MappingProtection } | Should -BeFalse
    }
}
