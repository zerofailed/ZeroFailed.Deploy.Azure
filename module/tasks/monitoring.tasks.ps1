# <copyright file="monitoring.tasks.ps1" company="Endjin Limited">
# Copyright (c) Endjin Limited. All rights reserved.
# </copyright>

. $PSScriptRoot/monitoring.properties.ps1

# Synopsis: Create an App Insights release annotation
task createAppInsightsReleaseAnnotation -If { !$SkipCreateAppInsightsReleaseAnnotation -and $IsAzureDevOpsRelease } `
                                        -After DeployCore `
                                        -Before PostDeploy {

    # Required configuration object:
    # @{
    #     Name = ''
    #     Properties = @{}
    #     WorkspaceResourceId = ''
    # }
    $configIsValid = $null -ne $AppInsightsReleaseAnnotationDetails -and
                     $AppInsightsReleaseAnnotationDetails.ContainsKey("Name") -and
                     $AppInsightsReleaseAnnotationDetails.ContainsKey("WorkspaceResourceId")

    if ($configIsValid) {
        # The defaults contain both keys. Validate their values after deferred evaluation.
        $name = Resolve-Value $AppInsightsReleaseAnnotationDetails.Name
        $workspaceResourceId = Resolve-Value $AppInsightsReleaseAnnotationDetails.WorkspaceResourceId
        $configIsValid = -not [string]::IsNullOrWhiteSpace($name) -and
                         -not [string]::IsNullOrWhiteSpace($workspaceResourceId)
    }

    if ($configIsValid) {
        Write-Build Green "Creating App Insights release annotation..."
        $properties = Resolve-Value $AppInsightsReleaseAnnotationDetails.Properties
    
        $annotation = @{         
            Id             = [Guid]::NewGuid()
            AnnotationName = $name
            EventTime      = (Get-Date).ToUniversalTime().GetDateTimeFormats("s")[0]
            Category       = "Deployment"
            Properties     = ConvertTo-Json $properties -Compress
        }        
        $annotation = ConvertTo-Json $annotation -Compress
        $annotation = Convert-UnicodeToEscapeHex -JsonString $annotation
        $uri = "https://management.azure.com{0}/Annotations?api-version=2020-02-02" -f $workspaceResourceId
    
        Invoke-AzRestMethod -Method PUT -Uri $uri -Payload $annotation | Out-Null
    }
    else {
        Write-Warning "Skipping App Insights release annotation, due to invalid configuration. 'AppInsightsReleaseAnnotationDetails' must provide non-empty values for 'Name' and 'WorkspaceResourceId'."
    }
}
