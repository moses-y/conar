import { expect, test } from 'bun:test'

import { releaseAnnouncement, releaseImageType } from './release-announcement'

const API_URL = 'https://api.tamery.test'
const IMAGE = { content_type: 'image/png', id: 7, name: 'whats-new.png' }
const ARCHIVE = { content_type: 'application/zip', id: 8, name: 'tamery.zip' }

test.each([
  ['no assets', []],
  ['only non-image assets', [ARCHIVE]],
  [
    'an image type the API does not serve',
    [{ ...IMAGE, name: 'whats-new.svg' }],
  ],
])('no announcement with %s', (_, assets) => {
  expect(releaseAnnouncement({ assets, body: 'Summary.' }, API_URL)).toBeNull()
})

test('the image asset is the picture, served by the API', () => {
  expect(
    releaseAnnouncement({ assets: [ARCHIVE, IMAGE], body: null }, API_URL)
  ).toEqual({
    image: 'https://api.tamery.test/release-assets/7/whats-new.png',
    summary: null,
  })
})

test.each([
  ['whats-new.png', 'image/png'],
  ['Whats-New.JPG', 'image/jpeg'],
  ['whats-new.svg', null],
  ['whats-new', null],
])('the type of %s', (name, type) => {
  expect<string | null>(releaseImageType(name)).toBe(type)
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
  expect(releaseAnnouncement({ assets: [IMAGE], body }, API_URL)?.summary).toBe(
    summary
  )
})
