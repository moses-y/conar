const IMAGE_TYPES = {
  avif: 'image/avif',
  gif: 'image/gif',
  jpeg: 'image/jpeg',
  jpg: 'image/jpeg',
  png: 'image/png',
  webp: 'image/webp',
} as const

const SKIPPED_BLOCK = /^(?:#|[-*+]\s|\d+[.)]\s|>|\||<|!\[)/u

const releaseSummary = (body: string) =>
  body
    .replaceAll(/<!--[\s\S]*?-->/gu, '')
    .replaceAll(/^```[\s\S]*?^```/gmu, '')
    .split(/\r?\n\s*\r?\n/u)
    .map((block) => block.trim())
    .filter((block) => block && !SKIPPED_BLOCK.test(block))
    .map((block) =>
      block
        .replaceAll(/!\[[^\]]*\]\([^)]*\)/gu, '')
        .replaceAll(/\[(?<text>[^\]]*)\]\([^)]*\)/gu, '$<text>')
        .replaceAll(/<[^>]+>|\*\*|__|`/gu, '')
        .replaceAll(/\s+/gu, ' ')
        .trim()
    )
    .find(Boolean) ?? null

const imageExtension = (name: string) => name.split('.').at(-1)?.toLowerCase()

/** WARN(contract): `routers/release-assets.ts` serves this path, so the repo's assets stay private. */
export const releaseAssetUrl = (
  apiUrl: string,
  asset: { id: number; name: string }
) => `${apiUrl}/release-assets/${asset.id}/${encodeURIComponent(asset.name)}`

export const releaseAnnouncement = (
  release: {
    assets: readonly { content_type: string; id: number; name: string }[]
    body?: string | null
  },
  apiUrl: string
) => {
  const asset = release.assets.find(
    (candidate) =>
      candidate.content_type.startsWith('image/') &&
      Object.hasOwn(IMAGE_TYPES, imageExtension(candidate.name) ?? '')
  )

  if (!asset) {
    return null
  }

  return {
    image: releaseAssetUrl(apiUrl, asset),
    summary: release.body ? releaseSummary(release.body) : null,
  }
}

export const releaseImageType = (name: string) =>
  IMAGE_TYPES[imageExtension(name) as keyof typeof IMAGE_TYPES] ?? null
