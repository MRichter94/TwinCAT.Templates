# TwinCAT.Templates

A .NET template package for creating TwinCAT libraries. It contains the library
starter only.

## Requirements

- A .NET SDK to build, install and run the template.
- TwinCAT XAE Shell or Visual Studio with TwinCAT XAE integration to build the
  generated library.
- TcUnit installed in the TwinCAT Library Repository to compile the included
  dummy test. Download an approved `.library` or `.compiled-library` from
  [TcUnit releases](https://github.com/tcunit/TcUnit/releases) and install it
  through **PLC > Library Repository > Install**. Verify that TcUnit and the
  Beckhoff library references resolve in the generated project.

## Build and install

Run these commands from the repository root:

```powershell
dotnet build TwinCAT.Templates.csproj
dotnet pack TwinCAT.Templates.csproj -c Release -o .\nupkgs
dotnet new install ".\nupkgs\TwinCAT.Templates.<version>.nupkg"
```

Replace `<version>` with the package version. To install directly from the
source instead of a package:

```powershell
dotnet new install .\content\twincat-library
```

Choose one installation method. If another installed template also uses the
`twincatlibrary` short name, uninstall that template first or select the
intended template as prompted by `dotnet new`.

## Generate a library

Use a short name that is valid as a TwinCAT PLC identifier, such as `Motion`:

```powershell
dotnet new twincatlibrary -n Motion
```

This creates `TcLib.Motion\Motion.sln` in the current directory. The generated
PLC project name and namespace are `Motion`; its library title and placeholder
are `TcLib.Motion`. To choose a different parent directory, use:

```powershell
dotnet new twincatlibrary -n Motion -o "C:\git\libraries"
```

The solution is then `C:\git\libraries\TcLib.Motion\Motion.sln`. Pass the
parent directory to `-o`, not the `TcLib.Motion` folder itself. Set the company
and author in the generated PLC project properties before releasing the library.

The starter contains standard GVLs, an empty configuration function and a TcUnit
dummy test. The generated README describes the workflow; its
[architecture documentation](content/twincat-library/TcLib.Template/docs/README.md)
explains the GVLs and configuration. The starter test program does not yet invoke
the TcUnit scheduler; configure and validate it before running tests. Generation
does not build the project, install PLC libraries, initialize Git or deploy to a target.

## Validate the template

```powershell
.\tests\Test-Template.ps1
.\tests\Test-Template.ps1 -PackagePath ".\nupkgs\TwinCAT.Templates.<version>.nupkg"
```

The checks use an isolated template installation and verify generated files,
project references, metadata and GUIDs. They do not compile TwinCAT projects or
run TcUnit. Build and check the generated project in TwinCAT and run its tests
on an approved test target after setting up the test program.
