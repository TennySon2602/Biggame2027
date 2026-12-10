<template>
  <!-- Trang chơi game chuyên dụng (kiểu khung giữa trang của Game24h) -->
  <div>
    <div style="display:flex; justify-content:space-between; align-items:center; margin-bottom:10px;">
      <h2 style="margin:0;">Chơi Chronos Realm 2D</h2>
      <button type="button" @click="toggleFullscreen" style="padding:6px 12px; cursor:pointer;">
        {{ isFullscreen ? 'Thu nhỏ khung' : 'Phóng to Toàn màn hình' }}
      </button>
    </div>
    <div :style="frameContainerStyle">
      <iframe
        :src="embedUrl"
        style="width:100%; height:100%; border:2px solid #333;"
        title="Chronos Realm 2D Play Frame"
        allow="fullscreen"
      />
    </div>
  </div>
</template>

<script setup lang="ts">
const { embedUrl, isFullscreen, toggleFullscreen } = useGameWindow()

const frameContainerStyle = computed(() =>
  isFullscreen.value
    ? { position: 'fixed', inset: '0', zIndex: '9999', background: '#000' }
    : { width: '960px', maxWidth: '100%', height: '560px', margin: '0 auto' }
)
</script>
