# ProRoof | SketchUp roof-geometry experiment

**Problem:** Roof design involves different ridge lines, pitches, faces, and architectural details. This Ruby extension explores a guided way to generate and inspect roof geometry inside SketchUp.

**Status:** Public source prototype. The presence of source and a SketchUp-specific test runner does not establish compatibility with a particular SketchUp release, geometry correctness on real building plans, or production readiness.

## Source to inspect

- [SketchUp extension registration](ProRoof.rb) declares the extension and its loader.
- [Core initialization](core.rb) wires menu entries, toolbars, geometry tools, and the wizard.
- [Geometry modules](geometry/) contain ridge, hip, gable, shed, mansard, and multi-zone generation logic.
- [Test runner](tests/test_runner.rb) aggregates geometry, helper, wizard and integration suites.

## Running within SketchUp

This code depends on SketchUp's Ruby API; a plain Ruby interpreter is not a substitute for the host application.

The registered loader in `ProRoof.rb` expects `ProRoof/core.rb` relative to the SketchUp Plugins directory. A packaged installation therefore needs `ProRoof.rb` at the Plugins root and the associated source folders below a `ProRoof/` directory. Review the paths and extension compatibility before installation.

After loading the extension in a supported SketchUp session, the test runner can be invoked in its Ruby Console:

```ruby
load '/path/to/SketchUp/Plugins/ProRoof/tests/test_runner.rb'
ProRoof::Tests::Runner.run_all
```

This is an invocation example, not a record that all tests passed. Manual model validation is still necessary, including degenerate building footprints, face orientation, multi-pitch transitions, and undo/redo.

## Attribution and limitations

The extension registration identifies ProRoof Studio as the publisher and contains an all-rights-reserved notice. Repository visibility is not permission to redistribute the software under an assumed open-source license. This work is shown as a source-level exploration; no client deployment, sealed drawing, engineering approval, or accuracy benchmark is claimed.
