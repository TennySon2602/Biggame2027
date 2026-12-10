<template>
  <!-- Wireframe Functional Homepage: Giữ cấu trúc tối giản để dễ thay bằng HTML/CSS xuất từ Figma -->
  <div class="wireframe-home">
    <section class="box">
      <h1>{{ summary?.gameTitle || 'Chronos Realm 2D' }} — Cổng Thông Tin Chính Thức</h1>
      <p>Môi trường: <strong>{{ summary?.env || 'Đang tải...' }}</strong></p>
      <button type="button" @click="openGame" style="padding: 10px 20px; font-weight: bold; cursor: pointer;">
        ▶ BẤM CHƠI NGAY (Mở cửa sổ đăng nhập & chơi game)
      </button>
      <button type="button" @click="refresh" style="margin-left: 8px; padding: 10px 14px; cursor: pointer;">
        Tải lại dữ liệu API
      </button>
      <p v-if="error" style="color: red;">Lỗi kết nối Backend Kotlin: {{ error.message }}</p>
    </section>

    <section class="box" v-if="summary">
      <h2>Tin tức mới nhất</h2>
      <ul>
        <li v-for="item in summary.news" :key="item.id">
          <strong>[{{ item.category }}] {{ item.title }}</strong> ({{ item.publishedAt }}) — {{ item.summary }}
        </li>
      </ul>
    </section>

    <section class="box" v-if="summary">
      <h2>Sự kiện & Lịch Trùm Vùng</h2>
      <ul>
        <li v-for="ev in summary.events" :key="ev.id">
          <strong>{{ ev.name }}</strong> • {{ ev.schedule }} (Vùng {{ ev.zoneId }}) — {{ ev.rewardHint }}
        </li>
      </ul>
    </section>

    <section class="box" v-if="summary">
      <h2>5 Hệ phái (Classes)</h2>
      <table border="1" cellpadding="6" cellspacing="0" width="100%">
        <thead>
          <tr>
            <th>Mã</th>
            <th>Tên Class</th>
            <th>Vai trò</th>
            <th>HP / MP gốc</th>
            <th>Vũ khí khóa Class</th>
          </tr>
        </thead>
        <tbody>
          <tr v-for="cls in summary.classes" :key="cls.code">
            <td>{{ cls.code }}</td>
            <td><strong>{{ cls.name }}</strong></td>
            <td>{{ cls.role }}</td>
            <td>{{ cls.baseHp }} / {{ cls.baseMp }}</td>
            <td>{{ cls.weapon }}</td>
          </tr>
        </tbody>
      </table>
    </section>

    <section class="box" v-if="summary">
      <h2>5 Vùng Đất & Trùm Vùng (Hỗ trợ Suy Yếu Vượt Cấp)</h2>
      <table border="1" cellpadding="6" cellspacing="0" width="100%">
        <thead>
          <tr>
            <th>Mã</th>
            <th>Tên Vùng</th>
            <th>Cấp đề xuất</th>
            <th>Trùm Vùng (Độc quyền Legendary/Mythic)</th>
            <th>Hồi sinh</th>
          </tr>
        </thead>
        <tbody>
          <tr v-for="z in summary.zones" :key="z.id">
            <td>{{ z.id }}</td>
            <td><strong>{{ z.name }}</strong></td>
            <td>Lv.{{ z.minLevel }} – {{ z.maxLevel }}</td>
            <td>{{ z.bossName }}</td>
            <td>{{ z.respawnMinutes }} phút</td>
          </tr>
        </tbody>
      </table>
    </section>
  </div>
</template>

<script setup lang="ts">
const { summary, error, refresh } = usePortalData()
const { openGame } = useGameWindow()
</script>

<style scoped>
.wireframe-home {
  display: flex;
  flex-direction: column;
  gap: 16px;
}
.box {
  background: #fff;
  border: 1px solid #ccc;
  padding: 16px;
}
</style>
