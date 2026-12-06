<script setup lang="ts">
import { computed, onBeforeUnmount, onMounted, ref } from 'vue'

// Days, hours, minutes and seconds until `to`, ticking. It's worked out in
// the browser from a date the server sent, so there's no inline script.
const props = defineProps<{ to: string }>()

const now = ref(Date.now())
let timer: ReturnType<typeof setInterval> | undefined
onMounted(() => (timer = setInterval(() => (now.value = Date.now()), 1000)))
onBeforeUnmount(() => clearInterval(timer))

const parts = computed(() => {
  const left = Math.max(0, new Date(props.to).getTime() - now.value)
  const seconds = Math.floor(left / 1000)
  return [
    ['days', Math.floor(seconds / 86_400)],
    ['hours', Math.floor(seconds / 3_600) % 24],
    ['mins', Math.floor(seconds / 60) % 60],
    ['secs', seconds % 60],
  ] as const
})
</script>

<template>
  <div class="countdown" role="timer" :aria-label="`${parts[0][1]} days, ${parts[1][1]} hours to go`">
    <span v-for="[label, value] in parts" :key="label" class="countdown-part" aria-hidden="true">
      <strong>{{ String(value).padStart(2, '0') }}</strong>
      <small>{{ label }}</small>
    </span>
  </div>
</template>
