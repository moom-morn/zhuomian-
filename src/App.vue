<script setup lang="ts">
import { computed } from 'vue'
import { invoke } from '@tauri-apps/api/core'
import { getCurrentWindow } from '@tauri-apps/api/window'
import { useActivity } from './useActivity'

const { skin, action, bubble, pet, road } = useActivity()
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
    <div class="scene" :class="{ walking: skin === 'walk', avenue: skin === 'walk' && road[0], paused: action === 'sleep' }">
      <div class="subject" :data-lane="skin === 'walk' ? road[1] : 'center'">
        <img @load.once="invoke('sprite_ready')" class="sprite" draggable="false" :src="sprite"
          :alt="names[skin]">
      </div>
    </div>
  </main>
</template>

<style scoped>
.pet { position: relative; width: 100vw; height: 100vh; user-select: none; -webkit-user-select: none; cursor: grab; }
.pet:active { cursor: grabbing; }
.scene {
  position: absolute;
  inset: 30px 0 0;
  overflow: hidden;
  pointer-events: none;
}
.subject { position: absolute; inset: 0; }
.subject[data-lane="left"] { transform: translateX(-24%); }
.subject[data-lane="right"] { transform: translateX(24%); }
.sprite { display: block; object-fit: contain; width: 100%; height: 100%; }
.avenue {
  background: url('/pets/avenue.gif') center / cover no-repeat;
  border-radius: 6%;
}
.avenue.paused { background-image: url('/pets/avenue-still.jpg'); }
.walking .sprite {
  position: relative;
  top: 6%;
  height: 90%;
}
.avenue .subject::before {
  content: '';
  position: absolute;
  inset: 88% 36% 3%;
  background: radial-gradient(ellipse, #171a2399, transparent 70%);
}
.bubble { position: absolute; left: 50%; transform: translateX(-50%); top: 2px; white-space: nowrap;
  background: #302622ee; color: white; padding: 4px 12px; border-radius: 16px; font: 600 14px/20px system-ui; }
</style>
