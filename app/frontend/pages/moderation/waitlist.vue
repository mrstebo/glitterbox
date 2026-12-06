<script setup lang="ts">
import { Head, Link } from '@inertiajs/vue3'
import { computed } from 'vue'
import AppLayout from '@/layouts/AppLayout.vue'

defineOptions({ layout: AppLayout })

const props = defineProps<{
  opens_at: string | null
  confirmed: number
  unconfirmed: number
  per_day: Record<string, number>
  usernames: string[]
}>()

// A little bar per day: the tallest day fills the height.
const days = computed(() => Object.entries(props.per_day))
const most = computed(() => Math.max(1, ...days.value.map(([, count]) => count)))
</script>

<template>
  <Head title="Waitlist" />

  <div class="moderation-page">
    <p><Link href="/moderation">← Moderation</Link></p>
    <h1>Waitlist</h1>
    <p>
      <strong>{{ confirmed }}</strong> {{ confirmed === 1 ? 'person' : 'people' }} waiting,
      and {{ unconfirmed }} still to confirm their email.
      <span v-if="opens_at">The doors open {{ new Date(opens_at).toLocaleString('en-GB', { dateStyle: 'long', timeStyle: 'short' }) }}.</span>
      <span v-else>Sign-ups are already open.</span>
    </p>

    <h2>Confirmations, the last 30 days</h2>
    <div v-if="days.length" class="waitlist-chart" role="img" :aria-label="`Confirmations per day: ${days.map(([d, n]) => `${d}: ${n}`).join(', ')}`">
      <div v-for="[day, count] in days" :key="day" class="waitlist-bar" :title="`${day}: ${count}`">
        <span :style="{ height: `${(count / most) * 100}%` }" />
      </div>
    </div>
    <p v-else class="hint">Nobody yet.</p>

    <h2>Usernames being held</h2>
    <p class="waitlist-names">
      <code v-for="name in usernames" :key="name">@{{ name }}</code>
    </p>
    <p class="hint">Email addresses aren't shown here, or anywhere else in Glitterbox. They're only used to send the waitlist emails.</p>
  </div>
</template>
