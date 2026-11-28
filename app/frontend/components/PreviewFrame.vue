<script setup lang="ts">
import { computed, onBeforeUnmount, onMounted, ref, useTemplateRef, watch } from 'vue'

// The editor's preview: the real profile page in a sandboxed iframe, drawn at a
// real screen width and scaled down to fit. Without that, a 460px-wide panel
// would only ever show the phone layout.
defineProps<{ name: string; title: string }>()

const DEVICES = { desktop: 1280, phone: 390 } as const
const LABELS = { desktop: 'Desktop', phone: 'Phone' } as const
type Device = keyof typeof DEVICES

const device = ref<Device>('desktop')
const fullScreen = ref(false)
const viewport = useTemplateRef<HTMLDivElement>('viewport')
const available = ref({ width: 0, height: 0 })

let observer: ResizeObserver | undefined
onMounted(() => {
  observer = new ResizeObserver(([entry]) => {
    available.value = { width: entry.contentRect.width, height: entry.contentRect.height }
  })
  if (viewport.value) observer.observe(viewport.value)
})
onBeforeUnmount(() => observer?.disconnect())

// Full screen on a desktop, the page gets the whole window (it's never narrower than a laptop).
const frameWidth = computed(() =>
  device.value === 'desktop' && fullScreen.value
    ? Math.max(DEVICES.desktop, available.value.width)
    : DEVICES[device.value],
)
// Shrink the page to fit, but never blow it up beyond its real size.
const scale = computed(() => (available.value.width ? Math.min(1, available.value.width / frameWidth.value) : 1))
// In the panel the preview is a fixed height. Full screen, it fills the window.
const frameHeight = computed(() => (fullScreen.value ? available.value.height / scale.value : 1000))

const frameStyle = computed(() => ({
  width: `${frameWidth.value}px`,
  height: `${frameHeight.value}px`,
  transform: `scale(${scale.value})`,
}))
const boxStyle = computed(() => (fullScreen.value ? {} : { height: `${frameHeight.value * scale.value}px` }))

function closeOnEscape(event: KeyboardEvent) {
  if (event.key === 'Escape') fullScreen.value = false
}

watch(fullScreen, (open) => {
  if (open) window.addEventListener('keydown', closeOnEscape)
  else window.removeEventListener('keydown', closeOnEscape)
})
onBeforeUnmount(() => window.removeEventListener('keydown', closeOnEscape))
</script>

<template>
  <div class="preview-frame" :class="{ 'is-full-screen': fullScreen }">
    <div class="preview-toolbar">
      <div class="preview-devices" role="radiogroup" aria-label="Preview size">
        <label v-for="(label, key) in LABELS" :key="key">
          <input v-model="device" type="radio" :value="key" />
          <span>{{ label }}</span>
        </label>
      </div>
      <button type="button" class="link-button" @click="fullScreen = !fullScreen">
        {{ fullScreen ? 'Close' : 'Full screen' }}
      </button>
    </div>

    <div ref="viewport" class="preview-viewport" :style="boxStyle">
      <iframe :name="name" sandbox="" :title="title" :style="frameStyle" />
    </div>
  </div>
</template>
