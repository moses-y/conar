import { Effect, Option } from 'effect'
import { Hono } from 'hono'

import { Releases } from '~/modules/release-announcement'
import { runtime } from '~/runtime'

export const releaseAssetsRouter = new Hono().get('/:id/:name', async (c) => {
  const id = Number(c.req.param('id'))
  if (!Number.isSafeInteger(id)) {
    return c.notFound()
  }
  const asset = await runtime.runPromise(
    Effect.andThen(Releases, (releases) =>
      releases.asset(id, c.req.param('name'))
    )
  )
  if (Option.isNone(asset)) {
    return c.notFound()
  }
  return c.body(asset.value.bytes, 200, {
    'cache-control': 'public, max-age=86400',
    'content-type': asset.value.type,
    'x-content-type-options': 'nosniff',
  })
})
