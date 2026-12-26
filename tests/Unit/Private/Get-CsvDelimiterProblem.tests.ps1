BeforeAll {
    $script:dscModuleName = 'XurrentHelpers'
    Import-Module -Name $script:dscModuleName
}

AfterAll {
    Get-Module -Name $script:dscModuleName -All | Remove-Module -Force
}

Describe 'Get-CsvDelimiterProblem' {
    It 'Should name <Expected> for one column "<Header>" read with "<Delimiter>"' -ForEach @(
        @{ Header = 'Subject;Requested by'; Delimiter = ','; Expected = "semicolons. Use -Delimiter ';'" }
        @{ Header = "Subject`tRequested by"; Delimiter = ','; Expected = 'tabs. Use -Delimiter "`t"' }
        @{ Header = 'Subject,Requested by'; Delimiter = ';'; Expected = "commas. Use -Delimiter ','" }
    ) {
        & (Get-Module $script:dscModuleName) { Get-CsvDelimiterProblem -Header $args[0] -Delimiter $args[1] } $Header $Delimiter |
            Should -BeExactly "The file is separated by $Expected"
    }

    It 'Should return nothing for columns that look right' -ForEach @(
        @{ Header = @('Subject', 'A;B') }
        @{ Header = @('Subject') }
    ) {
        & (Get-Module $script:dscModuleName) { param($h) Get-CsvDelimiterProblem -Header $h -Delimiter ',' } $Header | Should -BeNullOrEmpty
    }
}
