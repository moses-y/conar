# Releasing the CLI

For maintainers.

- Publish by running `.github/workflows/publish-cli.yml` by hand. npm takes trusted publishing only, never a token.
- A new `@tamery/cli-<target>` package: publish an empty `0.0.0` by hand, run `npm trust github @tamery/cli-<target> --file publish-cli.yml --repo wannabespace/tamery --allow-publish`, then publish from the workflow within 2 days.
- A prerelease version (one with a `-`) goes to npm `next`, never `latest`.
- Before the repo goes private, in this order: deploy the site and API; check that `install.sh` and `install.ps1` install the latest npm version and that tamery.app/releases lists releases; rewrite release bodies that link to the repo (PRs, compares, commits, `user-attachments`); then publish and switch the repo.
