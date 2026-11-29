<script setup lang="ts">
import { Head, useForm } from '@inertiajs/vue3'
import AppLayout from '@/layouts/AppLayout.vue'
import DisplayName from '@/components/DisplayName.vue'
import type { RichName } from '@/types/display-name'

defineOptions({ layout: AppLayout })

const props = defineProps<{
  profile: { username: string; display_name: string; name: RichName; profile_url: string }
  reasons: Record<string, string>
  yourself: boolean
  already_reported: boolean
}>()

const form = useForm({ username: props.profile.username, reason: '', note: '' })
</script>

<template>
  <Head :title="`Report ${profile.display_name}`" />

  <div class="card form confirm report-form">
    <h1>Report <DisplayName :name="profile.name" />?</h1>
    <p>
      Tell us what's wrong with <a :href="profile.profile_url">@{{ profile.username }}</a>'s profile. A moderator will look at it.
      They won't know it was you.
    </p>

    <template v-if="already_reported">
      <p class="hint">You've reported this profile. A moderator will look at it soon. Thanks for helping keep Glitterbox friendly. 💜</p>
      <p><a :href="profile.profile_url">Back to @{{ profile.username }}'s profile</a></p>
    </template>
    <p v-else-if="yourself" class="hint">That's you! If something's wrong with your own profile, you can change it in the editor.</p>
    <form v-else @submit.prevent="form.post('/reports')">
      <fieldset>
        <legend>What's wrong?</legend>
        <label v-for="(label, value) in reasons" :key="value" class="choice">
          <input v-model="form.reason" type="radio" name="reason" :value="value" required />
          {{ label }}
        </label>
        <small v-if="form.errors.reason" class="error">{{ [form.errors.reason].flat()[0] }}</small>
      </fieldset>

      <label>
        Anything else we should know? (optional)
        <textarea v-model="form.note" rows="4" maxlength="1000" />
      </label>

      <div class="actions">
        <button type="submit" class="button" :disabled="form.processing">Send report</button>
        <a :href="profile.profile_url">Never mind</a>
      </div>
    </form>
  </div>
</template>
