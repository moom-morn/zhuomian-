import { computed, onUnmounted, shallowRef, watch } from 'vue'
import { invoke } from '@tauri-apps/api/core'
import { listen } from '@tauri-apps/api/event'

const titles = {
  idle: '', sleep: '', love: '', typing: '', building: '正在构建…',
  success: '构建成功！', failure: '构建失败了…', commit: '提交成功！',
  rest: '喝口水，休息一下吧', codex: 'Codex 已完成本轮', hot: 'CPU 好烫！',
}
type Activity = keyof typeof titles

export function useActivity() {
  const saved = localStorage.getItem('skin')
  const skin = shallowRef<'cat' | 'photo' | 'walk'>(saved === 'cat' || saved === 'photo' ? saved : 'walk')
  type RoadSettings = [boolean, 'left' | 'center' | 'right']
  const road = shallowRef<RoadSettings>([true, 'center'])
  const sleeping = shallowRef(false)
  const background = shallowRef<Activity>('idle')
  const foreground = shallowRef<Activity | null>(null)
  const queue: Activity[] = []
  let timeout: number | undefined
  const action = computed(() => sleeping.value ? 'sleep' : foreground.value ?? background.value)
  const bubble = computed(() => titles[action.value])

  function show(next: Activity, duration = 5000) {
    clearTimeout(timeout)
    foreground.value = next
    timeout = window.setTimeout(() => {
      foreground.value = null
      const pending = queue.shift()
      if (pending) show(pending, pending === 'rest' ? 15000 : 5000)
    }, duration)
  }

  function pet() {
    sleeping.value = false
    show('love', 1000)
  }

  const subscriptions = [
    listen<RoadSettings>('road-changed', ({ payload }) => { road.value = payload }),
    listen<Activity>('background', ({ payload }) => { background.value = payload }),
    listen<Activity>('notification', ({ payload }) => {
      if (sleeping.value) return
      if (!foreground.value) show(payload, payload === 'rest' ? 15000 : 5000)
      else if (queue.length < 12) queue.push(payload)
    }),
    listen<string>('menu', ({ payload }) => {
      if (payload === 'cat' || payload === 'photo' || payload === 'walk') {
        skin.value = payload
        localStorage.setItem('skin', payload)
      } else if (payload === 'sleep') {
        sleeping.value = !sleeping.value
      } else if (Object.hasOwn(titles, payload)) {
        sleeping.value = false
        show(payload as Activity)
      }
    }),
  ]
  void invoke<RoadSettings>('road_settings').then(settings => { road.value = settings })
  watch(action, (value, previous) => {
    if (value === 'codex' || previous === 'codex') void invoke('run_to_cursor', { active: value === 'codex' })
  })
  onUnmounted(() => {
    clearTimeout(timeout)
    for (const subscription of subscriptions) void subscription.then(stop => stop())
  })
  return { skin, action, bubble, pet, road }
}
