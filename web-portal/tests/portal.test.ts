import { describe, expect, it } from 'vitest'
import { buildPortalSummaryUrl } from '../composables/usePortalData'
import { buildGameEmbedUrl } from '../composables/useGameWindow'

describe('Web Portal Figma-Ready Composables', () => {
  it('builds clean portal summary API URL without double slashes', () => {
    expect(buildPortalSummaryUrl('http://localhost:8081/')).toBe('http://localhost:8081/api/portal/summary')
    expect(buildPortalSummaryUrl('https://api.chronos.gg')).toBe('https://api.chronos.gg/api/portal/summary')
  })

  it('builds embedded Godot/HTML5 game iframe URL with API and WebSocket params', () => {
    const url = buildGameEmbedUrl('http://localhost:8081/', 'ws://localhost:8081/')
    expect(url).toContain('/game/index.html?')
    expect(url).toContain('api=http%3A%2F%2Flocalhost%3A8081')
    expect(url).toContain('ws=ws%3A%2F%2Flocalhost%3A8081')
  })
})
