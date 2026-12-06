<script setup lang="ts">
import { router } from '@inertiajs/vue3'
import { computed, ref } from 'vue'
import DisplayName from '@/components/DisplayName.vue'
import type { ProfileCardData } from '@/types/profile-card'

const props = defineProps<{ card: ProfileCardData; note?: string }>()

// The profile's own colours, as the same custom properties its page uses.
// Vue sets these through the browser's style API (CSSOM), not by writing a
// style="..." attribute into the HTML, so the app's strict Content Security
// Policy (style-src 'self') allows them.
const colours = computed(() => ({
  '--profile-accent': props.card.theme.accent,
  '--profile-text': props.card.theme.text,
  '--profile-background': props.card.theme.background,
}))

// Upvoting from the card: a POST (or a DELETE to take it back) from the app,
// then Inertia reloads the page's props, keeping your place on the page.
const voting = ref(false)
const toggleUpvote = () => {
  const options = { preserveScroll: true, onStart: () => (voting.value = true), onFinish: () => (voting.value = false) }
  if (props.card.voted) router.delete(`/upvotes/${props.card.username}`, options)
  else router.post('/upvotes', { username: props.card.username }, options)
}
</script>

<template>
  <div class="profile-card" :style="colours" :data-font="card.theme.font" :data-pattern="card.theme.pattern">
    <img v-if="card.avatar_url" :src="card.avatar_url" alt="" class="card-avatar" width="96" height="96" loading="lazy" />
    <span v-else class="card-avatar card-initial" aria-hidden="true">{{ card.username.charAt(0).toUpperCase() }}</span>
    <!-- The whole card is a link to the profile (see .card-link::after), apart from the upvote button. -->
    <a :href="card.profile_url" class="card-link card-name"><DisplayName :name="card.name" /></a>
    <span class="card-username">@{{ card.username }}</span>
    <span class="card-extras">
      <span v-if="card.founder" class="card-founder" title="A Glitterbox founder">{{ card.founder }}</span>
      <span v-if="card.mood" :title="`Feeling ${card.mood.name}`">{{ card.mood.emoji }}</span>
      <span v-if="card.playing" title="Has a song on their profile">♫</span>
      <small v-if="note">{{ note }}</small>
    </span>
    <button
      v-if="card.voted !== null"
      type="button"
      class="card-upvote"
      :aria-pressed="card.voted"
      :disabled="voting"
      :title="card.voted ? 'Take your upvote back' : `Upvote @${card.username}`"
      @click="toggleUpvote"
    >
      👍 {{ card.upvotes }}<span class="visually-hidden"> upvotes</span>
    </button>
    <span v-else-if="card.upvotes" class="card-upvote" :title="`${card.upvotes} upvotes`">👍 {{ card.upvotes }}</span>
  </div>
</template>
