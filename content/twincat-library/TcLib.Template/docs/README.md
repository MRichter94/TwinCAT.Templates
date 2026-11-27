# Introduction<!-- omit in toc -->

This library contains Template components for the TwinCAT environment. Add the
library's API, configuration and consumer documentation here as it is developed.

## Contents<!-- omit in toc -->

- [General](#general)

## General

The starter contains `GVL_TemplateErrors`, `GVL_TemplateConstants`,
`GVL_TemplateNullObjects`, `GVL_TemplateLibInternal` and
`GVL_TemplateLibConfiguration` under `src\GVLs`. Errors and Constants are
constant GVLs; library-internal/configuration declarations retain internal scope.

`src\POUs\General` contains the empty `F_ConfigureTemplateLibrary` function.
`src\POUs\Modules` is reserved for library modules and initially contains only
`.gitkeep` to preserve the empty folder. A dummy TcUnit test is under `src\Tests`.
The starter does not yet implement domain functionality.

