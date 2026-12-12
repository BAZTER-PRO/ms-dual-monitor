# Repository branch policy

- Keep `main` as the default branch and the only long-lived branch. Build and release all supported variants from `main`.
- Use temporary branches for pull requests. Delete each branch after its changes are merged or verified to be superseded. Use tags to identify released versions.
- Keep platform differences in build settings and optional features in application settings or command-line options.
