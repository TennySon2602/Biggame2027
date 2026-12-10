<template>
  <!-- Khung cửa sổ chơi game nổi kiểu Game24h (nhúng Godot 4 Web / HTML5 Client qua iframe) -->
  <div v-if="isOpen" class="game-modal-backdrop">
    <div :class="['game-modal-window', { fullscreen: isFullscreen }]">
      <div class="game-modal-bar">
        <span><strong>Chronos Realm 2D</strong> — Khung chơi game trực tuyến (Godot Web Client)</span>
        <div class="bar-actions">
          <button type="button" @click="toggleFullscreen">
            {{ isFullscreen ? 'Thu nhỏ' : 'Toàn màn hình' }}
          </button>
          <button type="button" @click="closeGame">Đóng [X]</button>
        </div>
      </div>
      <iframe
        :src="embedUrl"
        class="game-iframe"
        title="Chronos Realm 2D Game Window"
        allow="fullscreen"
      />
    </div>
  </div>
</template>

<script setup lang="ts">
const { isOpen, isFullscreen, embedUrl, closeGame, toggleFullscreen } = useGameWindow()
</script>

<style scoped>
.game-modal-backdrop {
  position: fixed;
  inset: 0;
  background: rgba(0, 0, 0, 0.78);
  display: flex;
  align-items: center;
  justify-content: center;
  z-index: 9999;
}
.game-modal-window {
  width: 960px;
  max-width: 96vw;
  height: 600px;
  max-height: 92vh;
  background: #111;
  border: 2px solid #444;
  display: flex;
  flex-direction: column;
}
.game-modal-window.fullscreen {
  width: 100vw;
  height: 100vh;
  max-width: 100vw;
  max-height: 100vh;
  border: none;
}
.game-modal-bar {
  display: flex;
  justify-content: space-between;
  align-items: center;
  padding: 8px 12px;
  background: #1e1e1e;
  color: #fff;
  font-size: 13px;
}
.bar-actions {
  display: flex;
  gap: 8px;
}
.bar-actions button {
  padding: 4px 10px;
  cursor: pointer;
}
.game-iframe {
  flex: 1;
  width: 100%;
  border: none;
}
</style>
