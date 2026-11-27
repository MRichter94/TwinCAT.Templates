param(
	[string]$Dotnet = 'dotnet',
	[string]$PackagePath
)

$ErrorActionPreference = 'Stop'
$repository = Split-Path $PSScriptRoot -Parent
$template = Join-Path $repository 'content\twincat-library'
$payload = Join-Path $template 'TcLib.Template'
$configuration = Get-Content -LiteralPath (Join-Path $template '.template.config\template.json') -Raw | ConvertFrom-Json
$work = Join-Path $env:TEMP ('TwinCAT.Templates.Tests-' + [guid]::NewGuid().ToString('N'))
$oldHome = $env:DOTNET_CLI_HOME
$oldTelemetry = $env:DOTNET_CLI_TELEMETRY_OPTOUT
$oldFirstRun = $env:DOTNET_SKIP_FIRST_TIME_EXPERIENCE
$oldCertificate = $env:DOTNET_GENERATE_ASPNET_CERTIFICATE
$generatedIds = New-Object 'System.Collections.Generic.HashSet[string]'

function Invoke-Dotnet {
	param([string[]]$Arguments)
	& $Dotnet @Arguments
	if ($LASTEXITCODE -ne 0) {
		throw "dotnet command failed ($LASTEXITCODE): $($Arguments -join ' ')"
	}
}

function Assert-Equal {
	param($Actual, $Expected, [string]$Label)
	if ($Actual -cne $Expected) {
		throw "$Label expected '$Expected', got '$Actual'"
	}
}

try {
	New-Item -ItemType Directory -Path $work | Out-Null
	$env:DOTNET_CLI_HOME = Join-Path $work 'cli'
	$env:DOTNET_CLI_TELEMETRY_OPTOUT = '1'
	$env:DOTNET_SKIP_FIRST_TIME_EXPERIENCE = '1'
	$env:DOTNET_GENERATE_ASPNET_CERTIFICATE = 'false'
	$hive = Join-Path $work 'hive'
	$installSource = $template
	if ($PackagePath) {
		$installSource = (Resolve-Path -LiteralPath $PackagePath).Path
	}
	Invoke-Dotnet -Arguments @('new', 'install', $installSource, '--debug:custom-hive', $hive)

	foreach ($name in @('Motion', 'IO')) {
		$output = Join-Path $work $name
		Invoke-Dotnet -Arguments @('new', 'twincatlibrary', '-n', $name, '-o', $output, '--debug:custom-hive', $hive)
		$root = Join-Path $output "TcLib.$name"
		$expected = @(Get-ChildItem -LiteralPath $payload -Recurse -File -Force | ForEach-Object {
			$_.FullName.Substring($payload.Length + 1).Replace('Template', $name)
		} | Sort-Object)
		$actual = @(Get-ChildItem -LiteralPath $root -Recurse -File -Force | ForEach-Object {
			$_.FullName.Substring($root.Length + 1)
		} | Sort-Object)
		Assert-Equal ($actual -join '|') ($expected -join '|') "$name file inventory"
		foreach ($required in @("$name.sln", "$name.tsproj", "src\$name.plcproj", 'src\UnitTests.TcTTO', '.gitignore', '.gitattributes', 'README.md', 'docs\README.md')) {
			if (-not (Test-Path -LiteralPath (Join-Path $root $required))) {
				throw "Missing generated file: $name $required"
			}
		}
		if (Test-Path -LiteralPath (Join-Path $root 'src\Library')) {
			throw "Unexpected src\Library in $name"
		}
		$expectedGvls = @('Errors', 'Constants', 'NullObjects', 'LibInternal', 'LibConfiguration') | ForEach-Object { "GVL_$name$_.TcGVL" } | Sort-Object
		$actualGvls = @(Get-ChildItem -LiteralPath (Join-Path $root 'src\GVLs') -File | Select-Object -ExpandProperty Name | Sort-Object)
		Assert-Equal ($actualGvls -join '|') ($expectedGvls -join '|') "$name standard GVL files"
		foreach ($gvlFile in $actualGvls) {
			[xml]$gvl = Get-Content -LiteralPath (Join-Path (Join-Path $root 'src\GVLs') $gvlFile) -Raw
			Assert-Equal $gvl.TcPlcObject.GVL.Name ([IO.Path]::GetFileNameWithoutExtension($gvlFile)) "$name GVL declaration name"
		}
		$pouFolders = @(Get-ChildItem -LiteralPath (Join-Path $root 'src\POUs') -Directory | Select-Object -ExpandProperty Name | Sort-Object)
		Assert-Equal ($pouFolders -join '|') 'General|Modules' "$name POU folders"
		[xml]$configure = Get-Content -LiteralPath (Join-Path $root "src\POUs\General\F_Configure${name}Library.TcPOU") -Raw
		Assert-Equal $configure.TcPlcObject.POU.Name "F_Configure${name}Library" "$name configuration function"

		$solution = Get-Content -LiteralPath (Join-Path $root "$name.sln") -Raw
		$solutionProject = [regex]::Match($solution, 'Project\("\{([^}]+)\}"\) = "([^\"]+)", "([^\"]+)", "\{([^}]+)\}"')
		if (-not $solutionProject.Success) { throw "Invalid solution project entry: $name" }
		Assert-Equal $solutionProject.Groups[1].Value 'B1E792BE-AA5F-4E3C-8C82-674BF9C0715B' "$name project type"
		Assert-Equal $solutionProject.Groups[2].Value $name "$name solution project name"
		Assert-Equal $solutionProject.Groups[3].Value "$name.tsproj" "$name solution reference"
		[xml]$system = Get-Content -LiteralPath (Join-Path $root "$name.tsproj") -Raw
		[xml]$plc = Get-Content -LiteralPath (Join-Path $root "src\$name.plcproj") -Raw
		Assert-Equal ([guid]$solutionProject.Groups[4].Value) ([guid]$system.TcSmProject.Project.ProjectGUID.Trim('{}')) "$name system GUID"
		$reference = $system.TcSmProject.Project.Plc.Project
		Assert-Equal $reference.Name $name "$name PLC reference name"
		Assert-Equal $reference.PrjFilePath "src\$name.plcproj" "$name PLC path"
		Assert-Equal $reference.TmcFilePath "src\$name.tmc" "$name TMC path"
		Assert-Equal $reference.Instance.Name "$name Instance" "$name instance name"
		$properties = $plc.Project.PropertyGroup
		$projectPouFolders = @($plc.Project.ItemGroup.Folder | Where-Object { $_.Include -like 'POUs\*' } | ForEach-Object { $_.Include } | Sort-Object)
		Assert-Equal ($projectPouFolders -join '|') 'POUs\General|POUs\Modules' "$name project POU folders"
		Assert-Equal ([guid]$reference.GUID.Trim('{}')) ([guid]$properties.ProjectGuid.Trim('{}')) "$name PLC GUID"
		Assert-Equal $properties.Name $name "$name PLC name"
		Assert-Equal $properties.DefaultNamespace $name "$name namespace"
		Assert-Equal $properties.Title "TcLib.$name" "$name library title"
		Assert-Equal $properties.Placeholder "TcLib.$name" "$name placeholder"
		Assert-Equal $properties.Company '' "$name company"
		Assert-Equal $properties.Author '' "$name author"
		$readme = Get-Content -LiteralPath (Join-Path $root 'README.md') -Raw
		if ($readme -notmatch [regex]::Escape("TcLib.$name") -or $readme -match 'Demcon') {
			throw "Incorrect generated README identity: $name"
		}

		$ids = @($system.TcSmProject.Project.ProjectGUID, $properties.ProjectGuid, $properties.Application, $properties.TypeSystem,
			$properties.Implicit_Task_Info, $properties.Implicit_KindOfTask, $properties.Implicit_Jitter_Distribution, $properties.LibraryReferences)
		$ids += [regex]::Match($solution, 'SolutionGuid = (\{[^}]+\})').Groups[1].Value
		$compileItems = @($plc.Project.ItemGroup.Compile | Where-Object { $_ })
		Assert-Equal $compileItems.Count 9 "$name compile item count"
		foreach ($item in $compileItems) {
			$file = Join-Path (Join-Path $root 'src') $item.Include
			if (-not (Test-Path -LiteralPath $file)) { throw "Missing compile item: $file" }
			[xml]$object = Get-Content -LiteralPath $file -Raw
			$ids += @($object.SelectNodes('//@Id') | ForEach-Object { $_.Value })
			$ids += @($object.SelectNodes('//TaskFBGuid | //Fb_init | //Fb_exit | //CycleUpdate | //PostCycleUpdate') | ForEach-Object { $_.InnerText })
			$sourceFile = Join-Path (Join-Path $payload 'src') $item.Include.Replace($name, 'Template')
			[xml]$source = Get-Content -LiteralPath $sourceFile -Raw
			$sourceCode = @($source.SelectNodes('//Declaration | //ST') | ForEach-Object { $_.InnerText.Replace('Template', $name) })
			$outputCode = @($object.SelectNodes('//Declaration | //ST') | ForEach-Object { $_.InnerText })
			Assert-Equal ($outputCode -join '|') ($sourceCode -join '|') "$name starter PLC code"
		}
		foreach ($id in $ids) {
			$value = ([guid]$id.Trim('{}')).ToString()
			if (-not $generatedIds.Add($value)) { throw "Repeated generated identity: $name $value" }
		}
		$xmlFiles = @(Get-ChildItem -LiteralPath $root -Recurse -File | Where-Object { $_.Extension -in @('.tsproj', '.plcproj', '.TcPOU', '.TcGVL', '.TcTTO') })
		foreach ($file in $xmlFiles) {
			$text = Get-Content -LiteralPath $file.FullName -Raw
			if ($text -match '\{[A-Za-z]+Guid\}') { throw "Unresolved GUID token in $($file.FullName)" }
			foreach ($id in $configuration.guids) {
				if ($text -match [regex]::Escape($id)) { throw "Source GUID was not regenerated: $id" }
			}
		}
		[xml]$task = Get-Content -LiteralPath (Join-Path $root 'src\UnitTests.TcTTO') -Raw
		Assert-Equal $task.TcPlcObject.Task.PouCall.Name 'PRG_TEST' "$name test program"
		Assert-Equal $task.TcPlcObject.Task.CycleTime '10000' "$name PLC task time"
		Assert-Equal $system.TcSmProject.Project.System.Tasks.Task.CycleTime '100000' "$name system task time"
		Assert-Equal $reference.Instance.Contexts.Context.CycleTime '10000000' "$name context task time"
		Write-Output "PASS: $name layout, standard GVLs/POUs, references, metadata, GUIDs and starter code"
	}
}
finally {
	$env:DOTNET_CLI_HOME = $oldHome
	$env:DOTNET_CLI_TELEMETRY_OPTOUT = $oldTelemetry
	$env:DOTNET_SKIP_FIRST_TIME_EXPERIENCE = $oldFirstRun
	$env:DOTNET_GENERATE_ASPNET_CERTIFICATE = $oldCertificate
	if (Test-Path -LiteralPath $work) {
		Remove-Item -LiteralPath $work -Recurse -Force
	}
}