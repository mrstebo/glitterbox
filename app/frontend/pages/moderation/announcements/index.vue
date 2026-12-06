<script setup lang="ts">
import { Head, Link } from '@inertiajs/vue3'
import AppLayout from '@/layouts/AppLayout.vue'

defineOptions({ layout: AppLayout })

defineProps<{
  announcements: { id: number; title: string; starts_at: string; ends_at: string | null; current: boolean }[]
}>()

const date = (iso: string | null) => (iso ? new Date(iso).toLocaleString('en-GB', { dateStyle: 'medium', timeStyle: 'short' }) : 'for good')
</script>

<template>
  <Head title="Announcements" />

  <div class="moderation-page">
    <p><Link href="/moderation">← Moderation</Link></p>
    <header class="home-section">
      <h1>Announcements</h1>
      <Link href="/moderation/announcements/new" class="button">New announcement</Link>
    </header>

    <table class="vote-table">
      <thead>
        <tr><th>Title</th><th>From</th><th>Until</th><th></th></tr>
      </thead>
      <tbody>
        <tr v-for="a in announcements" :key="a.id">
          <td>{{ a.title }} <small v-if="a.current" class="hint">(on the home page now)</small></td>
          <td>{{ date(a.starts_at) }}</td>
          <td>{{ date(a.ends_at) }}</td>
          <td><Link :href="`/moderation/announcements/${a.id}/edit`">Edit</Link></td>
        </tr>
      </tbody>
    </table>
    <p v-if="!announcements.length" class="hint">No announcements yet.</p>
  </div>
</template>
