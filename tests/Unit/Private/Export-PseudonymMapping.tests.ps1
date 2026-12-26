BeforeAll {
    $script:dscModuleName = 'XurrentHelpers'
    Import-Module -Name $script:dscModuleName

    $script:entries = @(
        [PSCustomObject]@{ Placeholder = 'Person-001'; Type = 'Name'; Value = 'Ada Example' }
        [PSCustomObject]@{ Placeholder = 'Person-002'; Type = 'Name'; Value = "Sample, `"Ben`"`r`nsecond line" }
    )

    function Invoke-Export
    {
        [CmdletBinding()]
        param ([string] $Path, [switch] $AllowUnprotected)
        & (Get-Module $script:dscModuleName) { Export-PseudonymMapping -Path $args[0] -Entry $args[1] -AllowUnprotected:$args[2] } $Path $script:entries $AllowUnprotected
    }

    function Get-NewPath
    {
        Join-Path (Join-Path $TestDrive ([System.Guid]::NewGuid().ToString())) 'test.mapping.csv'
    }
}

AfterAll {
    Get-Module -Name $script:dscModuleName -All | Remove-Module -Force
}

Describe 'Export-PseudonymMapping' {
    Context 'When the system can encrypt' {
        BeforeAll {
            Mock -ModuleName $script:dscModuleName -CommandName Test-MappingProtection -MockWith { $true }
            Mock -ModuleName $script:dscModuleName -CommandName Protect-MappingValue -MockWith { 'encrypted:' + [System.Convert]::ToBase64String([System.Text.Encoding]::UTF8.GetBytes($Value)) }
        }

        It 'Should write only encrypted values, also with -AllowUnprotected' {
            $path = Get-NewPath
            Invoke-Export -Path $path -AllowUnprotected
            $rows = @(Import-Csv -LiteralPath $path -Encoding UTF8)
            $rows[0].PSObject.Properties.Name | Should -Be @('Placeholder', 'Type', 'EncryptedValue')
            $rows.EncryptedValue | Should -Match '^encrypted:'
            [System.IO.File]::ReadAllText($path) | Should -Not -Match 'Ada|Ben|second line'
        }

        It 'Should replace an existing file and leave no temporary file' {
            $path = Get-NewPath
            Invoke-Export -Path $path
            Invoke-Export -Path $path
            Get-ChildItem -LiteralPath (Split-Path -Path $path) -Force | ForEach-Object Name | Should -Be 'test.mapping.csv'
        }

        It 'Should keep the existing file and write nothing when encrypting fails' {
            $path = Get-NewPath
            Invoke-Export -Path $path
            $before = [System.IO.File]::ReadAllText($path)
            Mock -ModuleName $script:dscModuleName -CommandName Protect-MappingValue -MockWith { throw 'encryption failed' }
            { Invoke-Export -Path $path } | Should -Throw '*encryption failed*'
            [System.IO.File]::ReadAllText($path) | Should -BeExactly $before
            Test-Path -LiteralPath "$path.tmp" | Should -BeFalse
        }
    }

    Context 'When the system cannot encrypt' {
        BeforeAll {
            Mock -ModuleName $script:dscModuleName -CommandName Test-MappingProtection -MockWith { $false }
        }

        It 'Should throw, name the way out and write nothing' {
            $path = Get-NewPath
            { Invoke-Export -Path $path } | Should -Throw '*only be encrypted on Windows*nothing was written*-AllowUnprotectedMapping*'
            Test-Path -LiteralPath (Split-Path -Path $path) | Should -BeFalse
        }

        It 'Should write clear text with a warning when told to' {
            $path = Get-NewPath
            Invoke-Export -Path $path -AllowUnprotected -WarningVariable warnings -WarningAction SilentlyContinue
            ($warnings -join '') | Should -Match 'written in clear text'
            ($warnings -join '') | Should -Not -MatchExactly 'Ada|Ben'
            $rows = @(Import-Csv -LiteralPath $path -Encoding UTF8)
            $rows.Value | Should -Be $script:entries.Value
        }
    }
}
