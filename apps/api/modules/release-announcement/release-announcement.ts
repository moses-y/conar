const MARKDOWN_IMAGE = /!\[[^\]]*\]\((?<url>[^)\s]+)/gu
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

export const releaseAnnouncement = (
  body: string | null | undefined,
  mainUrl: string
) => {
  if (!body) {
    return null
  }

  const image = Array.from(
    body.matchAll(MARKDOWN_IMAGE),
    (match) => match.groups?.url
  ).find((url) => url?.startsWith(`${mainUrl}/`))

  return image ? { image, summary: releaseSummary(body) } : null
}
