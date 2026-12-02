<script setup lang="ts">
import { Head, router } from '@inertiajs/vue3'
import { computed, ref } from 'vue'
import AppLayout from '@/layouts/AppLayout.vue'
import DisplayName from '@/components/DisplayName.vue'
import type { RichName } from '@/types/display-name'

defineOptions({ layout: AppLayout })

const props = defineProps<{
  profile: { username: string; display_name: string; name: RichName; profile_url: string; avatar_url: string | null; upvotes: number }
  yourself: boolean
  voted: boolean
  counts_from: string
}>()

// The vote only happens when you press the button: a POST from the app, with
// the app's CSRF token. A link on someone's profile only gets you here.
const processing = ref(false)
const options = { preserveScroll: true, onStart: () => (processing.value = true), onFinish: () => (processing.value = false) }
const upvote = () => router.post('/upvotes', { username: props.profile.username }, options)
const takeBack = () => router.delete(`/upvotes/${props.profile.username}`, options)

const waiting = computed(() => new Date(props.counts_from) > new Date())
const countsFrom = computed(() => new Date(props.counts_from).toLocaleDateString(undefined, { weekday: 'long', day: 'numeric', month: 'long' }))
</script>

<template>
  <Head :title="`Upvote ${profile.display_name}`" />

  <div class="card form confirm">
    <img v-if="profile.avatar_url" :src="profile.avatar_url" alt="" class="confirm-avatar" width="160" height="160" />
    <h1>Upvote <DisplayName :name="profile.name" />?</h1>
    <p>
      Like <a :href="profile.profile_url">@{{ profile.username }}</a>'s page? An upvote helps it into the
      <strong>Glitterbox favourites</strong> on the home page.
      <span class="upvote-count">👍 {{ profile.upvotes }} {{ profile.upvotes === 1 ? 'upvote' : 'upvotes' }} so far</span>
    </p>

    <p v-if="yourself" class="hint">That's you! You can't upvote your own page, but we're sure it's great. 😄</p>
    <template v-else-if="voted">
      <p class="hint">You've upvoted this page. Thanks! 💖</p>
      <div class="actions">
        <button type="button" class="link-button" :disabled="processing" @click="takeBack">Take my upvote back</button>
        <a :href="profile.profile_url">Back to their page</a>
      </div>
    </template>
    <template v-else>
      <p v-if="waiting" class="hint">
        Your account is brand new, so your upvotes will start counting towards the favourites on {{ countsFrom }}.
        (It's to stop people making lots of accounts to vote for themselves.)
      </p>
      <div class="actions">
        <button type="button" class="button" :disabled="processing" @click="upvote">👍 Upvote</button>
        <a :href="profile.profile_url">No thanks</a>
      </div>
    </template>
  </div>
</template>
