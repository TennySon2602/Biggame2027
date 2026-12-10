/**
 * Composable quản lý dữ liệu Trang chủ (Tin tức, Sự kiện, 5 Class, 5 Vùng).
 * FIGMA HANDOFF: Khi bạn xuất UI từ Figma, chỉ cần gọi `const { summary, pending, error, refresh } = usePortalData()`
 * và gán dữ liệu vào giao diện mới mà không cần sửa logic gọi API.
 */
export interface PortalSummary {
  gameTitle: string
  env: string
  classes: Array<{
    code: string
    name: string
    role: string
    baseHp: number
    baseMp: number
    weapon: string
  }>
  zones: Array<{
    id: string
    name: string
    minLevel: number
    maxLevel: number
    bossName: string
    respawnMinutes: number
  }>
  news: Array<{
    id: string
    title: string
    category: string
    publishedAt: string
    summary: string
  }>
  events: Array<{
    id: string
    name: string
    schedule: string
    zoneId: string
    rewardHint: string
  }>
}

export function buildPortalSummaryUrl(apiBase: string): string {
  return `${apiBase.replace(/\/+$/, '')}/api/portal/summary`
}

export function usePortalData() {
  const config = useRuntimeConfig()
  const url = buildPortalSummaryUrl(config.public.apiBase)

  const { data: summary, pending, error, refresh } = useFetch<PortalSummary>(url, {
    key: 'portal-summary',
    server: false
  })

  return {
    summary,
    pending,
    error,
    refresh
  }
}
