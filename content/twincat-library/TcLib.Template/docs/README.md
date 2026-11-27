# Template library architecture

The starter has no library functionality yet. Add the public API and describe
its use here as the library grows.

## Files

| File or folder | Purpose |
| --- | --- |
| `Template.sln`, `Template.tsproj` | Open the TwinCAT solution and system project. |
| `src\Template.plcproj` | PLC project with the library objects and references. |
| `src\GVLs` | Shared constants and library-wide data. |
| `src\POUs\General` | General functions, including the empty configurator. |
| `src\POUs\Modules` | Place for library function blocks and other objects. |
| `src\Tests` and `src\UnitTests.TcTTO` | TcUnit starter suite, program and task. |

Tests are part of the library PLC project, so TcUnit is needed to compile it.
A separate test project could remove that dependency from the library, but the
starter does not provide one; its setup and references must be tested separately.

## Global variable lists

| GVL | Intended use |
| --- | --- |
| `GVL_TemplateConstants` | Fixed, shared constants. |
| `GVL_TemplateErrors` | Fixed error codes owned by the library. |
| `GVL_TemplateLibConfiguration` | Internal settings shared by the library. |
| `GVL_TemplateLibInternal` | Other internal, library-wide state. |
| `GVL_TemplateNullObjects` | Null objects, if the library needs them. |

The constant and error GVLs contain `VAR_GLOBAL CONSTANT`; their values are not
set at runtime. Configuration and internal GVLs are `INTERNAL`. The null-object
GVL is not marked `INTERNAL` and has an initialization-order attribute. Check
that order in TwinCAT if you add null objects. Use only the GVLs you need and
avoid shared state when data belongs to one function block instance.

## Library configuration

`F_ConfigureTemplateLibrary` is an empty placeholder: it sets nothing and does
not yet return a meaningful result. If the library needs shared settings,
implement this public function as the entry point. Validate the inputs before
writing settings to the appropriate internal GVL, regardless of its name.
Return `TRUE` only when configuration succeeds. Do not use it to set constants,
error codes or ordinary internal state. Configure per-instance settings on the
instance instead.

For example, a library could add an internal `nLimit : UINT` to
`GVL_TemplateLibConfiguration`, then implement the function as follows:

```iecst
FUNCTION F_ConfigureTemplateLibrary : BOOL
VAR_INPUT
    nLimit : UINT;
END_VAR

F_ConfigureTemplateLibrary := FALSE;
IF nLimit > 0 THEN
    GVL_TemplateLibConfiguration.nLimit := nLimit;
    F_ConfigureTemplateLibrary := TRUE;
END_IF
```

This is an example, not generated functionality. The application calls the
function during initialization, checks the result and does not use the affected
library functions if configuration fails. Settings are shared by all library
instances; document defaults, valid values and whether reconfiguration is allowed.
Avoid changing shared settings while other tasks use them unless access is safe.

