<script setup lang="ts">
import { Deferred, Head, Link, useForm } from '@inertiajs/vue3'
import AppLayout from '@/layouts/AppLayout.vue'
import DisplayName from '@/components/DisplayName.vue'
import type { RichName } from '@/types/display-name'

defineOptions({ layout: AppLayout })

const props = defineProps<{
  profile: { username: string; display_name: string; name: RichName; profile_url: string; avatar_url: string | null }
  status: 'you' | 'friend' | 'requested' | 'asked_you' | 'none'
  connection?: { steps: number; through: RichName[] } | null
}>()

// The request only happens when you press the button: a POST from the app,
// with the app's CSRF token. A link on someone's profile only gets you here.
const form = useForm({ username: props.profile.username })
</script>

<template>
  <Head :title="`Add ${profile.display_name} as a friend`" />

  <div class="card form confirm">
    <img v-if="profile.avatar_url" :src="profile.avatar_url" alt="" class="confirm-avatar" width="160" height="160" />
    <h1>Add <DisplayName :name="profile.name" /> as a friend?</h1>
    <p>
      <a :href="profile.profile_url">@{{ profile.username }}</a> will get a friend request, and you'll be friends if
      they accept.
    </p>

    <Deferred v-if="status !== 'you' && status !== 'friend'" data="connection">
      <template #fallback><p class="connection hint">Working out how you know each other…</p></template>
      <p v-if="connection" class="connection">
        <span class="chain">
          You
          <template v-for="(name, index) in connection.through" :key="index"> → <strong><DisplayName :name="name" /></strong></template>
          → <DisplayName :name="profile.name" />
        </span>
        <small>
          {{ connection.steps === 2 ? 'You have a friend in common.' : `You're ${connection.steps} steps apart.` }}
        </small>
      </p>
      <p v-else class="connection hint">You don't have any friends in common yet (apart from Daisy 🐾).</p>
    </Deferred>

    <p v-if="status === 'you'" class="hint">That's you! You're already your own best friend. 😄</p>
    <p v-else-if="status === 'friend'" class="hint">You're already friends.</p>
    <p v-else-if="status === 'requested'" class="hint">You've already sent them a request.</p>
    <template v-else>
      <p v-if="status === 'asked_you'" class="hint">They've already asked you, so this makes you friends straight away.</p>
      <div class="actions">
        <button type="button" class="button" :disabled="form.processing" @click="form.post('/friend_requests')">
          Send friend request
        </button>
        <a :href="profile.profile_url">No thanks</a>
      </div>
    </template>

    <p class="form-footer"><Link href="/friends">See all your friends</Link></p>
  </div>
</template>
