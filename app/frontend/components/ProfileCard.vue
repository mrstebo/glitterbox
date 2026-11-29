<script setup lang="ts">
import { computed } from 'vue'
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
</script>

<template>
  <a :href="card.profile_url" class="profile-card" :style="colours" :data-font="card.theme.font" :data-pattern="card.theme.pattern">
    <img v-if="card.avatar_url" :src="card.avatar_url" alt="" class="card-avatar" width="96" height="96" loading="lazy" />
    <span v-else class="card-avatar card-initial" aria-hidden="true">{{ card.username.charAt(0).toUpperCase() }}</span>
    <span class="card-name"><DisplayName :name="card.name" /></span>
    <span class="card-username">@{{ card.username }}</span>
    <span class="card-extras">
      <span v-if="card.mood" :title="`Feeling ${card.mood.name}`">{{ card.mood.emoji }}</span>
      <span v-if="card.playing" title="Has a song on their profile">♫</span>
      <small v-if="note">{{ note }}</small>
    </span>
  </a>
</template>
