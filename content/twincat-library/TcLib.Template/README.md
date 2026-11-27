# TcLib.Template <!-- omit in toc -->

TwinCAT project containing Template elements to be used within a TwinCAT solution.

Open root `Template.sln`. It references root `Template.tsproj`, which references
`src\Template.plcproj` and the build-generated `src\Template.tmc`. PLC content is
directly under `src`; the PLC name/namespace is `Template` and the library
title/placeholder is `TcLib.Template`. Set the company and author in the PLC
project properties before releasing the library.

- [Prerequisites](#prerequisites)
- [Workflow](#workflow)
- [Releases](#releases)
- [Documentation](#documentation)
- [Testing](#testing)
  - [Adding tests](#adding-tests)
  - [Mock objects](#mock-objects)
  - [Automated testing](#automated-testing)
- [Releasing](#releasing)
  - [Versioning](#versioning)
- [Local testing with library](#local-testing-with-library)
  - [Save as library](#save-as-library)
  - [Most recent alpha version](#most-recent-alpha-version)
  - [Use Project reference](#use-project-reference)

## Prerequisites

Open the solution in TwinCAT XAE Shell or a supported Visual Studio installation
with TwinCAT XAE integration. The included dummy test requires TcUnit to compile.

Install TcUnit once per development or CI build environment, not per library:

1. Download the team's approved `.library` or `.compiled-library` asset from the
   [TcUnit releases](https://github.com/tcunit/TcUnit/releases).
2. In XAE, select **PLC > Library Repository > Install** and install the file.
3. Verify that `TcUnit` resolves under the PLC project's **References**, then rebuild.

The reference is already present; generating this project does not install
TcUnit. Use the same approved version on developer machines and build agents.
An unresolved reference can cause `TcUnit.FB_TestSuite`, `AssertTrue` and
`TEST_FINISHED` compilation errors.

## Workflow

1. Add library objects and document the public API. Set the company and author.
2. Add shared settings only when needed. Implement and call the configurator
   during application initialization; check its result before using the library.
   See [architecture and configuration](docs/README.md).
3. Add tests, connect the TcUnit scheduler and run the tests on an approved target.
4. Use a project reference or install the library locally. Check references,
   versions and the consuming project's build.
5. Build and validate the library and a consumer before releasing a version.

## Releases

Record approved versions and release notes in this project's GitLab Releases.
The starter does not configure a release pipeline or package feed.

## Documentation

Documentation can be found in the [docs](docs/README.md) folder.

## Testing

Testing is done using the [TcUnit](https://tcunit.org/) framework.

The starter includes `src\Tests\PRG_TEST.TcPOU`, a dummy test suite and the
`src\UnitTests.TcTTO` task. Verify TcUnit execution in the cyclic program and
task wiring before running tests; the empty starter program does not yet invoke
the TcUnit scheduler. Activate only an explicitly approved test target.

### Adding tests

Tests are added by creating a new function block which extends `TcUnit.FB_TestSuite`. A test suite should be created per function block.
Each method of the test suite is a test case.

Every test case should be called from the body of the test suite. The body of the test suite is executed by the TcUnit framework.

Declare test suites in `PRG_TEST` and wire the TcUnit scheduler into its cyclic
execution. Declaration alone does not execute the empty starter program's tests.

Some rules to adhere to when adding tests:

- All test suites should be marked as `INTERNAL`, eg `FUNCTION_BLOCK INTERNAL FB_DigitalInput_Test`.
- A test suite is named after the function block to test, appended with `_Test`.
- Whenever possible tests should be executed in parallel using `TEST('testname')`
- Always strive to keep all data required to execute the test as local as possible, eg setup the test within the method using local variables
- Function block variable in the test is named `sut` (Subject Under Test).

### Mock objects

Mock objects are created in order to isolate testing of units which have dependencies on certain interfaces. The mock will present itself as this interface without adding any functionality, except returning everything is OK, or returning a value which was predefined in the test.

Mock objects should **NOT** be marked as `INTERNAL` in contrast to the test suites themselves. Mock objects can be re-used by tests from other projects which use interfaces from the current project.

### Automated testing

No separate runner project or server configuration is supplied. Configure and
validate the intended test environment and [TcUnit-Runner](https://tcunit.org/tcunit-runner-user-manual/)
workflow before claiming automated execution. Generating this project does not
build, activate or run PLC tests.

## Releasing

Build and validate the library and representative consumers before releasing.
Configure versioning, package feeds and CI explicitly; a merge to `main` does
not automatically create a package, tag or release in this starter.

### Versioning

Use [semantic versioning](https://semver.org/). If GitVersion is adopted, configure
and validate it separately; it is not installed or wired by this starter.

For breaking changes, update the major version using the project's configured
versioning workflow. A commit message alone does not change this starter's version.

## Local testing with library

In order to use the library locally there are three options.

1. Save as library and install.
2. Set most recent alpha version with TwinCAT Library manager.
3. Use TwinCAT Project references (From TwinCAT 3.1.4026)

### Save as library

When development for the library is done it's possible to install it locally in order to test the library with the TwinCAT branch.

On the Template Library solution:
1. Right click on `src\Template.plcproj` and select `Save as library and install`.

On TwinCAT solution: 
1. Open the consuming PLC project's `References` > `TcLib.Template`.
2. Select the resolution with the desired version.

### Most recent alpha version

Precondition: A validated prerelease has been published to your configured feed.

In the TwinCAT solution: 
1. Go to `TwinCAT Library Manager` > `Add Library`. (Make sure `Include prerelease` is on)
2. On `TcLib.Template`, select the required prerelease and install it.

### Use Project reference

On TwinCAT 3.1.4026 or later, add a reference to `src\Template.plcproj` from the
consuming project. Verify provider versions, namespace resolution and consumer
builds for the selected TwinCAT environment.
