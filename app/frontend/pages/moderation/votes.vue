<script setup lang="ts">
import { Head, Link, router } from '@inertiajs/vue3'
import AppLayout from '@/layouts/AppLayout.vue'
import DisplayName from '@/components/DisplayName.vue'
import type { RichName } from '@/types/display-name'

defineOptions({ layout: AppLayout })

type Reason = 'new_account' | 'not_in_good_standing' | 'owners_ip' | 'shared_ip'
type Voter = { username: string; profile_url: string; joined_at: string; voted_at: string; reason: Reason; connection: string | null }
type OddProfile = {
  username: string
  name: RichName
  profile_url: string
  avatar_url: string | null
  votes: number
  counted: number
  score: number
  left_out: Partial<Record<Reason, number>>
  voters: Voter[]
}

defineProps<{ profiles: OddProfile[]; reasons: Record<Reason, string>; trusted_after: string }>()

const ago = (iso: string) => {
  const hours = Math.floor((Date.now() - new Date(iso).getTime()) / 3_600_000)
  return hours < 1 ? 'under an hour' : hours < 24 ? `${hours}h` : `${Math.floor(hours / 24)}d`
}

const clear = (profile: OddProfile) => {
  const count = profile.votes - profile.counted
  if (confirm(`Remove the ${count} upvotes for @${profile.username} that don't count?`)) {
    router.post(`/moderation/votes/${profile.username}/clear`, {}, { preserveScroll: true })
  }
}
</script>

<template>
  <Head title="Odd-looking votes" />

  <div class="moderation-page">
    <p><Link href="/moderation">← Moderation</Link></p>
    <h1>Odd-looking votes</h1>
    <p class="hint">
      Profiles where lots of the upvotes don't count: from accounts less than {{ trusted_after }} old, or from the same
      connection as the owner or each other. They're already left out of the favourites. Look at who's voting, then
      decide: a family sharing wifi, or someone stuffing the box?
    </p>

    <article v-for="profile in profiles" :key="profile.username" class="card moderation-case">
      <header>
        <a :href="profile.profile_url" class="case-person">
          <img v-if="profile.avatar_url" :src="profile.avatar_url" alt="" class="avatar" width="40" height="40" />
          <DisplayName :name="profile.name" />
        </a>
        <span class="hint">{{ profile.votes }} upvotes, {{ profile.counted }} counted, score {{ profile.score }}</span>
      </header>

      <ul class="case-reports">
        <li v-for="(count, reason) in profile.left_out" :key="reason">{{ count }} × {{ reasons[reason] }}</li>
      </ul>

      <table class="vote-table">
        <thead>
          <tr><th>Voter</th><th>Account</th><th>Voted</th><th>Connection</th><th>Why it doesn't count</th></tr>
        </thead>
        <tbody>
          <tr v-for="voter in profile.voters" :key="voter.username">
            <td><a :href="voter.profile_url">@{{ voter.username }}</a></td>
            <td>{{ ago(voter.joined_at) }} old</td>
            <td>{{ ago(voter.voted_at) }} ago</td>
            <td>{{ voter.connection ?? '–' }}</td>
            <td>{{ reasons[voter.reason] }}</td>
          </tr>
        </tbody>
      </table>

      <div class="case-actions">
        <button type="button" class="button" @click="clear(profile)">Remove the votes that don't count</button>
      </div>
    </article>
    <p v-if="!profiles.length" class="card hint">Nothing odd-looking. 🎉</p>
  </div>
</template>
