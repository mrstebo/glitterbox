<script setup lang="ts">
import { Head, useForm } from '@inertiajs/vue3'
import { computed } from 'vue'
import AppLayout from '@/layouts/AppLayout.vue'

defineOptions({ layout: AppLayout })

type Profile = {
  username: string
  display_name: string
  about_me: string | null
}

const props = defineProps<{
  profile: Profile
  public_url: string
}>()

const form = useForm({
  display_name: props.profile.display_name,
  about_me: props.profile.about_me ?? '',
})

const ABOUT_ME_LIMIT = 5000
const charactersLeft = computed(() => ABOUT_ME_LIMIT - form.about_me.length)

function submit() {
  form.patch('/profile', { preserveScroll: true })
}
</script>

<template>
  <Head title="Edit your profile" />

  <div class="editor">
    <form class="card form" @submit.prevent="submit">
      <h1>Edit your profile</h1>

      <label>
        Display name
        <input v-model="form.display_name" maxlength="40" required />
        <small v-if="form.errors.display_name" class="error">{{ form.errors.display_name[0] }}</small>
      </label>

      <label>
        About me
        <textarea v-model="form.about_me" rows="10" :maxlength="ABOUT_ME_LIMIT" />
        <small class="hint" :class="{ error: charactersLeft < 100 }">{{ charactersLeft }} characters left</small>
        <small v-if="form.errors.about_me" class="error">{{ form.errors.about_me[0] }}</small>
      </label>

      <div class="actions">
        <button type="submit" class="button" :disabled="form.processing || !form.isDirty">Save</button>
        <span v-if="form.isDirty" class="hint">You have unsaved changes</span>
        <a :href="public_url" target="_blank">View your page ↗</a>
      </div>
    </form>

    <!-- A live preview, straight from the form state. Text only for now: {{ }} always escapes. -->
    <aside class="preview" aria-label="Preview">
      <p class="preview-label">Preview</p>
      <h2>{{ form.display_name || profile.username }}</h2>
      <p class="username">@{{ profile.username }}</p>
      <p class="about">{{ form.about_me || 'Nothing here yet.' }}</p>
    </aside>
  </div>
</template>
