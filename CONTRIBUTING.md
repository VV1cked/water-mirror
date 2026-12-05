# Contributing

Issues, suggestions, small fixes, larger changes and independent forks are welcome.
English is convenient but not required.

There is no required issue before a pull request, no template, no contributor
license agreement (CLA), no Developer Certificate of Origin (DCO) sign-off,
and no special commit message format. A short explanation of a change is
appreciated. Tests are welcome, especially for numerical changes, but their
absence is not an automatic reason to reject a contribution.

Keep implementation files in the relevant `src/` subsystem, demonstration code
and configuration in `examples/`, and regression tests in `tests/`. The root
contains documentation/metadata and small entry points; launchers should
delegate to those directories. Run `run_water_mirror_tests` from MATLAB or GNU Octave 11.3.0
with Qt (or `run_water_mirror_tests(false)` without graphics). Independent Python
validation is in `tools/validation/`.

Please contribute only material you are entitled to share, without confidential
tank geometry, customer data, credentials or other third-party material that
cannot be redistributed. Unless you explicitly state otherwise, contributions
intentionally submitted for inclusion are offered under Apache-2.0 in accordance
with section 5 of the project license.

This is an experimental, AI-agent-developed project with no active maintenance
planned. There is no promise of review, response, acceptance or support. Feel free
to fork it, make changes and use them independently under the license.
