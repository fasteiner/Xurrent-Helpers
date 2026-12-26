BeforeAll {
    $script:dscModuleName = 'XurrentHelpers'
    Import-Module -Name $script:dscModuleName
}

AfterAll {
    Get-Module -Name $script:dscModuleName -All | Remove-Module -Force
}

Describe 'Assert-UniqueOutputPath' {
    It 'Should accept different output files' {
        $targets = @([PSCustomObject]@{ Path = 'a'; OutputPath = 'x' }, [PSCustomObject]@{ Path = 'b'; OutputPath = 'y' })
        { & (Get-Module $script:dscModuleName) { param($t) Assert-UniqueOutputPath -Target $t } $targets } | Should -Not -Throw
    }

    It 'Should name both input files when they share an output file' {
        $targets = @([PSCustomObject]@{ Path = 'one/a'; OutputPath = 'x' }, [PSCustomObject]@{ Path = 'two/a'; OutputPath = 'x' })
        { & (Get-Module $script:dscModuleName) { param($t) Assert-UniqueOutputPath -Target $t } $targets } | Should -Throw "*'one/a' and 'two/a' would both be written to x*"
    }
}
