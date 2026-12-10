/**
 * Composable điều khiển khung cửa sổ chơi game (giống Game24h).
 * FIGMA HANDOFF: Gắn nút "CHƠI NGAY" trong giao diện Figma vào `openGame()`.
 */
export function buildGameEmbedUrl(apiBase: string, wsBase: string): string {
  const params = new URLSearchParams({
    api: apiBase.replace(/\/+$/, ''),
    ws: wsBase.replace(/\/+$/, '')
  })
  return `/game/index.html?${params.toString()}`
}

export function useGameWindow() {
  const config = useRuntimeConfig()
  const isOpen = useState<boolean>('game-window-open', () => false)
  const isFullscreen = useState<boolean>('game-window-fullscreen', () => false)

  const embedUrl = computed(() =>
    buildGameEmbedUrl(config.public.apiBase, config.public.wsBase)
  )

  function openGame() {
    isOpen.value = true
  }

  function closeGame() {
    isOpen.value = false
    isFullscreen.value = false
  }

  function toggleFullscreen() {
    isFullscreen.value = !isFullscreen.value
  }

  return {
    isOpen,
    isFullscreen,
    embedUrl,
    openGame,
    closeGame,
    toggleFullscreen
  }
}
