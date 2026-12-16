<script setup lang="ts">
import { computed } from 'vue'
import { invoke } from '@tauri-apps/api/core'
import { getCurrentWindow } from '@tauri-apps/api/window'
import { useActivity } from './useActivity'

const { skin, action, bubble, pet } = useActivity()
const names = { cat: '原版小橘', photo: '自定义照片', walk: '迎面走来' }
const sprite = computed(() => {
  if (skin.value === 'walk') {
    return action.value === 'sleep' ? '/pets/walk-sleep.png' : '/pets/walk-idle.webp'
  }
  return `/pets/${skin.value}-${action.value}.webp`
})
const walkingHints: Record<string, string> = { love: '♥', sleep: 'Zzz', typing: '⌨' }
const message = computed(() => bubble.value || (skin.value === 'walk' && walkingHints[action.value]))
let press: { x: number, y: number } | undefined

function start(event: PointerEvent) {
  if (event.button !== 0) return
  press = { x: event.screenX, y: event.screenY }
  const target = event.currentTarget as HTMLElement
  target.setPointerCapture(event.pointerId)
}
async function move(event: PointerEvent) {
  if (!press || Math.hypot(event.screenX - press.x, event.screenY - press.y) < 3) return
  press = undefined
  await invoke('cancel_run')
  await getCurrentWindow().startDragging()
}
function release() {
  if (press) pet()
  press = undefined
}
</script>

<template>
  <main class="pet" @contextmenu.prevent="invoke('popup')" @pointerdown="start"
    @pointermove="move" @pointerup="release" @pointercancel="press = undefined">
    <span v-if="message" class="bubble">{{ message }}</span>
    <img @load.once="invoke('sprite_ready')" class="sprite" draggable="false" :src="sprite"
      :alt="names[skin]">
  </main>
</template>

<style scoped>
.pet { position: relative; width: 180px; height: 210px; user-select: none; -webkit-user-select: none; cursor: grab; }
.pet:active { cursor: grabbing; }
.sprite { object-fit: contain; position: absolute; bottom: 0; width: 180px; height: 180px; pointer-events: none; }
.bubble { position: absolute; left: 50%; transform: translateX(-50%); top: 2px; white-space: nowrap;
  background: #302622ee; color: white; padding: 4px 12px; border-radius: 16px; font: 600 14px/20px system-ui; }
</style>
