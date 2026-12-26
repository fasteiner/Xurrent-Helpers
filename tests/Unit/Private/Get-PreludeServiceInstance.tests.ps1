BeforeAll {
    $script:dscModuleName = 'XurrentHelpers'
    Import-Module -Name $script:dscModuleName
}

AfterAll {
    Get-Module -Name $script:dscModuleName -All | Remove-Module -Force
}

Describe 'Get-PreludeServiceInstance' {
    It 'Should read <Name>' -ForEach @(
        @{ Name = 'one instance on the line'; Text = "**Service Instances:** inst A`n`n**Keywords:** k"; Expected = @('inst A') }
        @{ Name = 'the layout of version 0.8.0'; Text = "**Service Instances:** inst A`ninst B`ninst C`n`n**Keywords:** k"; Expected = @('inst A', 'inst B', 'inst C') }
        @{ Name = 'the layout of version 0.8.0 directly followed by metadata'; Text = "**Service Instances:** inst A`ninst B`n**Keywords:** k"; Expected = @('inst A', 'inst B') }
        @{ Name = 'a list'; Text = "**Service Instances:**`n- inst A`n- inst B`n`n**Keywords:** k"; Expected = @('inst A', 'inst B') }
        @{ Name = 'a list after an empty line'; Text = "**Service Instances:** `n`n* inst A`n* inst B`n`nFree text"; Expected = @('inst A', 'inst B') }
        @{ Name = 'a list with empty lines between its items'; Text = "**Service Instances:**`n- inst A`n`n- inst B`n`n`n- inst C`n`n**Keywords:** k`n- no instance"; Expected = @('inst A', 'inst B', 'inst C') }
        @{ Name = 'a list below a filled line'; Text = "**Service Instances:** inst A`n- inst B`n* inst C`n`nFree text"; Expected = @('inst A', 'inst B', 'inst C') }
        @{ Name = 'a list with one entry'; Text = "**Service Instances:**`n- inst A"; Expected = @('inst A') }
        @{ Name = 'names that start with a hyphen'; Text = "**Service Instances:**`n- - inst A`n- inst - B"; Expected = @('- inst A', 'inst - B') }
    ) {
        foreach ($prelude in $Text, ($Text -replace "`n", "`r`n"))
        {
            $result = @(& (Get-Module $script:dscModuleName) { param($p) Get-PreludeServiceInstance -Prelude $p } $prelude)
            $result | Should -Be $Expected
        }
    }

    It 'Should return nothing for <Name>' -ForEach @(
        @{ Name = 'an empty prelude'; Text = '' }
        @{ Name = 'a prelude without the line'; Text = "# Title`n`n- a list`n" }
        @{ Name = 'an empty line followed by metadata'; Text = "**Service Instances:** `n`n**Keywords:** k`n- no instance" }
        @{ Name = 'an empty line at the end'; Text = '**Service Instances:**' }
        @{ Name = 'an empty line followed by free text'; Text = "**Service Instances:**`n`nFree text`n- no instance" }
    ) {
        $result = @(& (Get-Module $script:dscModuleName) { param($p) Get-PreludeServiceInstance -Prelude $p } $Text)
        $result.Count | Should -Be 0
    }
}
