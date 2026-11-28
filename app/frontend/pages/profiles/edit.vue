<script setup lang="ts">
import { Head, useForm } from '@inertiajs/vue3'
import { computed, ref, watch } from 'vue'
import AppLayout from '@/layouts/AppLayout.vue'
import { contrastRatio } from '@/lib/contrast'

defineOptions({ layout: AppLayout })

type Profile = {
  username: string
  display_name: string
  about_me: string | null
}

type Theme = {
  accent: string
  text: string
  background: string
  font: string
  pattern: string
}

const props = defineProps<{
  profile: Profile
  theme: Theme
  default_theme: Theme
  fonts: Record<string, string>
  patterns: Record<string, string>
  public_url: string
}>()

const form = useForm({
  display_name: props.profile.display_name,
  about_me: props.profile.about_me ?? '',
  // A copy, so editing the form never changes the prop it came from.
  theme: { ...props.theme },
})

const ABOUT_ME_LIMIT = 5000
const charactersLeft = computed(() => ABOUT_ME_LIMIT - form.about_me.length)

// The same custom properties the public page sets, so the preview matches it exactly.
const themeStyle = computed(() => ({
  '--profile-accent': form.theme.accent,
  '--profile-text': form.theme.text,
  '--profile-background': form.theme.background,
}))

// WCAG asks for at least 4.5:1 for body text.
const contrast = computed(() => contrastRatio(form.theme.text, form.theme.background))
const hardToRead = computed(() => contrast.value < 4.5)

// Errors for the theme come back as "theme.accent", "theme.font" and so on.
const themeErrors = computed(() =>
  Object.entries(form.errors)
    .filter(([field]) => field.startsWith('theme.'))
    .flatMap(([, messages]) => messages ?? []),
)

// About me can hold HTML now, so the preview shows what the *server* makes of it
// (see ProfilesController#preview). The editor never renders raw user input itself.
const aboutMeHtml = ref('')
let previewTimer: ReturnType<typeof setTimeout> | undefined

async function refreshPreview() {
  const token = decodeURIComponent(document.cookie.match(/XSRF-TOKEN=([^;]+)/)?.[1] ?? '')
  const response = await fetch('/profile/preview', {
    method: 'POST',
    headers: { 'Content-Type': 'application/json', 'X-CSRF-Token': token },
    body: JSON.stringify({ about_me: form.about_me }),
  })
  if (response.ok) aboutMeHtml.value = (await response.json()).html
}

watch(
  () => form.about_me,
  () => {
    clearTimeout(previewTimer)
    previewTimer = setTimeout(refreshPreview, 200)
  },
  { immediate: true },
)

function resetTheme() {
  form.theme = { ...props.default_theme }
}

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
        <textarea v-model="form.about_me" rows="8" :maxlength="ABOUT_ME_LIMIT" />
        <small class="hint">You can use a little HTML: <code>&lt;b&gt;</code>, <code>&lt;a&gt;</code>, lists and images.</small>
        <small class="hint" :class="{ error: charactersLeft < 100 }">{{ charactersLeft }} characters left</small>
        <small v-if="form.errors.about_me" class="error">{{ form.errors.about_me[0] }}</small>
      </label>

      <fieldset class="theme">
        <legend>Theme</legend>

        <div class="colours">
          <label>
            <input v-model="form.theme.accent" type="color" />
            Accent
          </label>
          <label>
            <input v-model="form.theme.text" type="color" />
            Text
          </label>
          <label>
            <input v-model="form.theme.background" type="color" />
            Background
          </label>
        </div>
        <small v-if="hardToRead" class="error">
          Your text might be hard to read on that background (contrast {{ contrast.toFixed(1) }}:1, aim for 4.5:1).
        </small>

        <label>
          Font
          <select v-model="form.theme.font">
            <option v-for="(name, key) in fonts" :key="key" :value="key">{{ name }}</option>
          </select>
        </label>

        <span class="field-label" id="pattern-label">Background pattern</span>
        <div class="patterns" role="radiogroup" aria-labelledby="pattern-label">
          <label v-for="(name, key) in patterns" :key="key" class="pattern">
            <input v-model="form.theme.pattern" type="radio" name="pattern" :value="key" />
            <span class="glitterbox-profile swatch" :data-pattern="key" :style="themeStyle" />
            {{ name }}
          </label>
        </div>

        <small v-for="message in themeErrors" :key="message" class="error">{{ message }}</small>

        <button type="button" class="link-button" @click="resetTheme">Reset theme</button>
      </fieldset>

      <div class="actions">
        <button type="submit" class="button" :disabled="form.processing || !form.isDirty">Save</button>
        <span v-if="form.isDirty" class="hint">You have unsaved changes</span>
        <a :href="public_url" target="_blank">View your page ↗</a>
      </div>
    </form>

    <!-- The real profile markup and stylesheet, themed from the form as you go. -->
    <aside class="preview" aria-label="Preview">
      <p class="preview-label">Preview</p>
      <div
        class="glitterbox-profile preview-page"
        :data-font="form.theme.font"
        :data-pattern="form.theme.pattern"
        :style="themeStyle"
      >
        <main class="profile">
          <h1>{{ form.display_name || profile.username }}</h1>
          <p class="username">@{{ profile.username }}</p>
          <section class="about">
            <h2>About me</h2>
            <!-- Server-rendered HTML from /profile/preview, not raw input. See the post. -->
            <div v-if="aboutMeHtml" v-html="aboutMeHtml" />
            <p v-else>Nothing here yet.</p>
          </section>
        </main>
      </div>
    </aside>
  </div>
</template>
