import { expect, test } from 'bun:test'

import { releaseAnnouncement } from './release-announcement'

const MAIN_URL = 'https://tamery.test'
const IMAGE = 'https://tamery.test/release-images/v1.0.0.png'

test.each([
  ['no body', null],
  ['no image', 'Summary.'],
  ['an image hosted elsewhere', 'Summary.\n\n![](https://example.com/a.png)'],
  ['a link to an image', `Summary.\n\n[shot](${IMAGE})`],
])('no announcement with %s', (_, body) => {
  expect(releaseAnnouncement(body, MAIN_URL)).toBeNull()
})

test('the first image on the site is the picture', () => {
  expect(
    releaseAnnouncement(
      `![](https://example.com/a.png)\n\n![What's new](${IMAGE} "Tamery")`,
      MAIN_URL
    )
  ).toEqual({ image: IMAGE, summary: null })
})

test.each([
  [
    'the first paragraph of AI notes',
    'Adds DuckDB.\r\nAnd a CLI.\r\n\r\n### New & improved\r\n\r\n- Connect to DuckDB.',
    'Adds DuckDB. And a CLI.',
  ],
  ['prose after a heading', '## 1.0\n\nFaster grid.', 'Faster grid.'],
  [
    'inline markup stripped',
    '**New:** see [docs](https://x.dev) and `tamery`.',
    'New: see docs and tamery.',
  ],
  ['numbered list skipped', '1. First\n2. Second\n\nSummary.', 'Summary.'],
  [
    'an image line skipped',
    '![shot](https://x.dev/a.png)\n\nSummary.',
    'Summary.',
  ],
  [
    'comments and code skipped',
    '<!-- draft -->\n\n```sql\nselect 1\n```\n\nSummary.',
    'Summary.',
  ],
  ['no prose', '### Fixes\n\n- Fixed a bug.', null],
])('summary: %s', (_, body, summary) => {
  expect(
    releaseAnnouncement(`${body}\n\n![](${IMAGE})`, MAIN_URL)?.summary
  ).toBe(summary)
})
