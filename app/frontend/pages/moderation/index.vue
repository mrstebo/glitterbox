<script setup lang="ts">
import { Head, Link } from '@inertiajs/vue3'
import AppLayout from '@/layouts/AppLayout.vue'
import ModerationCaseCard, { type Case } from '@/components/ModerationCaseCard.vue'

defineOptions({ layout: AppLayout })

defineProps<{ cases: Case[]; actions: Record<string, string>; decided_today: number }>()
</script>

<template>
  <Head title="Moderation" />

  <div class="moderation-page">
    <h1>Moderation</h1>
    <p class="hint">
      Appeals first, then the most reported, then the oldest. Every decision is logged, and the owner is told why.
      You've made {{ decided_today }} {{ decided_today === 1 ? 'decision' : 'decisions' }} today.
    </p>
    <p><Link href="/moderation/votes">👍 Odd-looking votes</Link>: profiles whose upvotes might be stuffed.</p>
    <p><Link href="/moderation/competitions">🏆 Competitions</Link>: set them up, and see how they're going.</p>
    <p><Link href="/moderation/announcements">📣 Announcements</Link>: news for the home page.</p>
    <p><Link href="/moderation/waitlist">⏳ Waitlist</Link>: who's waiting for the doors to open.</p>

    <ModerationCaseCard v-for="kase in cases" :key="kase.id" :kase="kase" :actions="actions" />
    <p v-if="!cases.length" class="card hint">Nothing waiting. 🎉</p>
  </div>
</template>
