<script setup lang="ts">
import { Head, Link, router } from '@inertiajs/vue3'
import { ref } from 'vue'
import AppLayout from '@/layouts/AppLayout.vue'
import ProfileCard from '@/components/ProfileCard.vue'
import type { ProfileCardData } from '@/types/profile-card'

defineOptions({ layout: AppLayout })

const props = defineProps<{
  entry: { id: number; card: ProfileCardData }
  competition: { slug: string; title: string; emoji: string; voting: boolean }
  yours: boolean
  picked: boolean
  instead_of: string | null
}>()

// The pick only happens when you press the button: a POST from the app, with
// the app's CSRF token. The link on an entry only gets you here.
const processing = ref(false)
const pick = () =>
  router.post('/competition_votes', { entry: props.entry.id }, {
    onStart: () => (processing.value = true),
    onFinish: () => (processing.value = false),
  })
</script>

<template>
  <Head :title="`Vote for @${entry.card.username}`" />

  <div class="card form confirm vote-confirm">
    <ProfileCard :card="entry.card" />
    <h1>Pick @{{ entry.card.username }}'s entry?</h1>
    <p>
      In <Link :href="`/competitions/${competition.slug}`">{{ competition.emoji }} {{ competition.title }}</Link>. You get one
      pick, and you can change it until voting closes.
    </p>

    <p v-if="!competition.voting" class="hint">Voting isn't open.</p>
    <p v-else-if="yours" class="hint">That's your entry! Pick someone else's. 😄</p>
    <p v-else-if="picked" class="hint">This is your pick. Good choice! 💖</p>
    <template v-else>
      <p v-if="instead_of" class="hint">This changes your pick from @{{ instead_of }}'s entry.</p>
      <div class="actions">
        <button type="button" class="button" :disabled="processing" @click="pick">🗳️ Pick this entry</button>
        <a :href="entry.card.profile_url">Look again</a>
      </div>
    </template>
  </div>
</template>
