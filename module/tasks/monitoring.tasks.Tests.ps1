Describe 'createAppInsightsReleaseAnnotation' {
    BeforeEach {
        # InvokeBuild exposes task and property as aliases during a build.
        function Add-TestTask {
            param (
                [Parameter(Position = 0)] [string] $Name,
                [Parameter(Position = 1)] [scriptblock] $Action,
                [scriptblock] $If,
                [string[]] $After,
                [string[]] $Before
            )
            $script:taskAction = $Action
        }
        function Get-TestProperty { param ($Name, $Default) $Default }
        Set-Alias -Name task -Value Add-TestTask -Scope Local
        Set-Alias -Name property -Value Get-TestProperty -Scope Local

        function Write-Build { param ($Color, $Text) }
        function Resolve-Value {
            param ($Value)
            if ($Value -is [scriptblock]) { $Value.Invoke() } else { $Value }
        }
        function Convert-UnicodeToEscapeHex { param ($JsonString) $JsonString }
        function Invoke-AzRestMethod {
            param ($Method, $Uri, $Payload)
            $requests.Add(@{ Method = $Method; Uri = $Uri; Payload = $Payload })
        }
        $requests = [System.Collections.Generic.List[object]]::new()
        . "$PSScriptRoot/monitoring.tasks.ps1"
    }

    It 'skips the default configuration' {
        & $script:taskAction
        $requests.Count | Should -Be 0
    }

    It 'skips a null configuration' {
        $AppInsightsReleaseAnnotationDetails = $null
        & $script:taskAction
        $requests.Count | Should -Be 0
    }

    It 'skips a missing workspace ID' {
        $AppInsightsReleaseAnnotationDetails = @{ Name = 'release' }
        & $script:taskAction
        $requests.Count | Should -Be 0
    }

    It 'skips a whitespace-only name before evaluating the properties' {
        $AppInsightsReleaseAnnotationDetails = @{
            Name = '   '
            WorkspaceResourceId = '/workspace'
            Properties = { throw 'Unexpected property evaluation' }
        }
        & $script:taskAction
        $requests.Count | Should -Be 0
    }

    It 'checks a deferred workspace ID after resolving it' {
        $AppInsightsReleaseAnnotationDetails.Name = 'release'
        $AppInsightsReleaseAnnotationDetails.WorkspaceResourceId = { $null }
        & $script:taskAction
        $requests.Count | Should -Be 0
    }

    It 'uses the resolved values in the request' {
        $AppInsightsReleaseAnnotationDetails.Name = { 'release' }
        $AppInsightsReleaseAnnotationDetails.WorkspaceResourceId = { '/workspace' }
        & $script:taskAction
        $requests.Count | Should -Be 1
        $requests[0].Method | Should -Be 'PUT'
        $requests[0].Uri | Should -Be 'https://management.azure.com/workspace/Annotations?api-version=2020-02-02'
        ($requests[0].Payload | ConvertFrom-Json).AnnotationName | Should -Be 'release'
    }
}
