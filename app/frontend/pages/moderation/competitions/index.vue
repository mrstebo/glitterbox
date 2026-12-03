<script setup lang="ts">
import { Head, Link } from '@inertiajs/vue3'
import AppLayout from '@/layouts/AppLayout.vue'
import { when, type Phase } from '@/types/competition'

defineOptions({ layout: AppLayout })

defineProps<{
  competitions: { slug: string; title: string; emoji: string; phase: Phase; entries_open_at: string; voting_closes_at: string; entries: number; votes: number }[]
}>()
</script>

<template>
  <Head title="Competitions" />

  <div class="moderation-page">
    <p><Link href="/moderation">← Moderation</Link></p>
    <header class="home-section">
      <h1>Competitions</h1>
      <Link href="/moderation/competitions/new" class="button">New competition</Link>
    </header>

    <table class="vote-table">
      <thead>
        <tr><th>Competition</th><th>Phase</th><th>Runs</th><th>Entries</th><th>Votes</th><th></th></tr>
      </thead>
      <tbody>
        <tr v-for="c in competitions" :key="c.slug">
          <td><Link :href="`/competitions/${c.slug}`">{{ c.emoji }} {{ c.title }}</Link></td>
          <td>{{ c.phase }}</td>
          <td>{{ when(c.entries_open_at) }} to {{ when(c.voting_closes_at) }}</td>
          <td>{{ c.entries }}</td>
          <td>{{ c.votes }}</td>
          <td><Link :href="`/moderation/competitions/${c.slug}/edit`">Edit</Link></td>
        </tr>
      </tbody>
    </table>
    <p v-if="!competitions.length" class="card hint">No competitions yet.</p>
  </div>
</template>
