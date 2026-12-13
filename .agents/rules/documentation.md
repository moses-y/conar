# Documentation rules

Docs are MDX in `docs/` (built by `apps/docs`), nav `docs/docs.json`, style `docs/AGENTS.md`.

- **Update in the same task** what a user sees or does, and anything a page quotes (label, shortcut, limit, default, URL): grep `docs/` for the old value. Register new pages in `docs.json`. Skip refactors, tests, tooling and CI unless asked.

## Release notes

- Publish ToDesktop drafts in version order: a draft is tagged only on publish, so out of order the notes repeat.
- The what's-new card is the first `tamery.app` image in the `v<version>` body (16:9, 1600×900, deployed first); its first paragraph is the line.
