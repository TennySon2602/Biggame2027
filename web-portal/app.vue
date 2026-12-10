<template>
  <div class="portal-shell">
    <!-- Wireframe Header: Thay bằng Navbar từ Figma sau -->
    <header class="portal-nav">
      <strong>CHRONOS REALM 2D</strong>
      <nav class="nav-links">
        <NuxtLink to="/">Trang chủ</NuxtLink>
        <NuxtLink to="/play">Chơi game (Trang riêng)</NuxtLink>
      </nav>
      <button type="button" class="play-cta" @click="openGame">
        ▶ CHƠI NGAY (Mở khung game)
      </button>
    </header>

    <main class="portal-content">
      <NuxtPage />
    </main>

    <!-- Khung cửa sổ chơi game nổi kiểu Game24h -->
    <GameWindowModal />
  </div>
</template>

<script setup lang="ts">
const { openGame } = useGameWindow()
</script>

<style>
body {
  margin: 0;
  font-family: system-ui, -apple-system, sans-serif;
  background: #fafafa;
  color: #111;
}
.portal-nav {
  display: flex;
  align-items: center;
  justify-content: space-between;
  padding: 12px 24px;
  border-bottom: 1px solid #ddd;
  background: #fff;
  gap: 16px;
}
.nav-links {
  display: flex;
  gap: 16px;
}
.play-cta {
  padding: 8px 16px;
  font-weight: 700;
  cursor: pointer;
}
.portal-content {
  max-width: 1080px;
  margin: 24px auto;
  padding: 0 16px;
}
</style>
