<script setup lang="ts">
import type { RichName } from '@/types/display-name'
import { Head, Link, router, useForm, usePage, usePoll } from '@inertiajs/vue3'
import { computed, onMounted, onWatcherCleanup, ref, useTemplateRef, watch } from 'vue'
import AppLayout from '@/layouts/AppLayout.vue'
import { contrastRatio } from '@/lib/contrast'
import LayoutEditor, { type Layout } from '@/components/LayoutEditor.vue'
import PreviewFrame from '@/components/PreviewFrame.vue'
import TopFriendsPicker from '@/components/TopFriendsPicker.vue'
import DisplayNameField from '@/components/DisplayNameField.vue'
import ModerationNotices, { type Notice } from '@/components/ModerationNotices.vue'

defineOptions({ layout: AppLayout })

type Profile = {
  username: string
  display_name: string
  about_me: string | null
  show_on_home: boolean
}

type Theme = {
  accent: string
  text: string
  background: string
  font: string
  pattern: string
}

// A seasonal pattern you can pick while its competition is running (or the
// one you already have, which you keep).
type Seasonal = {
  pattern: string
  name: string
  emoji: string
  competition: string | null
  slug: string | null
  palettes: [string, string, string][]
}

type Widgets = {
  mood: string
  interests: Record<string, string>
  now_playing_url: string
  layout: Layout
  top_friend_usernames: string[]
}

const props = defineProps<{
  profile: Profile
  theme: Theme
  widgets: Widgets
  friends: { username: string; display_name: string; name: RichName }[]
  moods: Record<string, string>
  interest_labels: Record<string, string>
  layout_templates: Record<string, { label: string; sections: string[] }>
  widget_labels: Record<string, string>
  section_labels: Record<string, string>
  default_theme: Theme
  fonts: Record<string, string>
  patterns: Record<string, string>
  seasonal: Seasonal[]
  public_url: string
  preview_url: string
  avatar_url: string | null
  moderation: { picture: 'checking' | 'waiting' | null; notices: Notice[] }
}>()

// While a new picture is being checked, ask for its status every couple of
// seconds (just these two props), so it appears as soon as it's approved.
const poll = usePoll(2000, { only: ['moderation', 'avatar_url'] }, { autoStart: false })
watch(
  () => props.moderation.picture,
  (status) => (status === 'checking' ? poll.start() : poll.stop()),
  { immediate: true },
)

const form = useForm({
  display_name: props.profile.display_name,
  about_me: props.profile.about_me ?? '',
  show_on_home: props.profile.show_on_home,
  // A copy, so editing the form never changes the prop it came from.
  theme: { ...props.theme },
  mood: props.widgets.mood,
  interests: { ...props.widgets.interests },
  now_playing_url: props.widgets.now_playing_url,
  layout: props.widgets.layout,
  top_friend_usernames: [...props.widgets.top_friend_usernames],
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

// Just a hint while typing: the server (NowPlaying) decides what's really allowed.
const nowPlayingService = computed(() => {
  const url = form.now_playing_url.trim()
  if (!url) return ''
  if (/^https?:\/\/(www\.|m\.|music\.)?youtube\.com\/watch\?|^https?:\/\/youtu\.be\//.test(url)) return 'YouTube'
  if (/^https?:\/\/open\.spotify\.com\//.test(url)) return 'Spotify'
  return 'unknown'
})

// The preview is the real profile page, rendered by the preview host from the
// unsaved form and shown in a sandboxed iframe. A hidden form posts into it, so
// the editor never handles the HTML itself (and the preview gets the profile's
// own Content Security Policy).
const previewForm = useTemplateRef<HTMLFormElement>('previewForm')

function refreshPreview() {
  previewForm.value?.requestSubmit()
}

watch(
  () => [form.display_name, form.about_me, form.theme, form.mood, form.interests, form.now_playing_url, form.layout, form.top_friend_usernames, props.avatar_url],
  () => {
    const timer = setTimeout(refreshPreview, 250)
    // If anything changes again before the timer fires, start again.
    onWatcherCleanup(() => clearTimeout(timer))
  },
  { deep: true },
)

onMounted(refreshPreview)

// The picture uploads on its own, straight away, rather than with the rest of the form.
const page = usePage()
const uploading = ref(false)

function uploadAvatar(event: Event) {
  const file = (event.target as HTMLInputElement).files?.[0]
  if (!file) return
  router.post('/profile/avatar', { avatar: file }, {
    forceFormData: true,
    preserveScroll: true,
    onStart: () => (uploading.value = true),
    onFinish: () => (uploading.value = false),
  })
}

function removeAvatar() {
  router.delete('/profile/avatar', { preserveScroll: true })
}

function resetTheme() {
  form.theme = { ...props.default_theme }
}

// A competition's suggested colours, and its seasonal pattern, in one click.
function usePalette([accent, text, background]: [string, string, string], pattern: string) {
  form.theme = { ...form.theme, accent, text, background, pattern }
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

      <ModerationNotices :notices="moderation.notices" />

      <div class="avatar-upload">
        <img v-if="avatar_url" :src="avatar_url" alt="Your profile picture" class="avatar" width="96" height="96" />
        <span v-else class="avatar avatar-blank" aria-hidden="true">{{ profile.username.charAt(0).toUpperCase() }}</span>
        <div class="avatar-actions">
          <label class="button">
            {{ uploading ? 'Uploading…' : avatar_url ? 'Change picture' : 'Add a picture' }}
            <input type="file" accept="image/jpeg,image/png,image/webp" class="visually-hidden" :disabled="uploading" @change="uploadAvatar" />
          </label>
          <button v-if="avatar_url" type="button" class="link-button" @click="removeAvatar">Remove</button>
          <small class="hint">JPEG, PNG or WebP, up to 5MB. We resize it and remove its hidden details (like where it was taken).</small>
          <small v-if="moderation.picture === 'checking'" class="hint picture-status">⏳ Checking your new picture…</small>
          <small v-else-if="moderation.picture === 'waiting'" class="hint picture-status">
            👀 A person is going to look at your new picture before it goes up. Until then, everyone sees your old one.
          </small>
          <small v-for="message in page.props.errors?.avatar ?? []" :key="message" class="error">{{ message }}</small>
        </div>
      </div>

      <DisplayNameField v-model="form.display_name" :errors="form.errors.display_name ? [form.errors.display_name].flat() : []" />

      <label>
        About me
        <textarea v-model="form.about_me" rows="8" :maxlength="ABOUT_ME_LIMIT" />
        <small class="hint">You can use a little HTML: <code>&lt;b&gt;</code>, <code>&lt;a&gt;</code>, lists and images.</small>
        <small class="hint" :class="{ error: charactersLeft < 100 }">{{ charactersLeft }} characters left</small>
        <small v-if="form.errors.about_me" class="error">{{ form.errors.about_me[0] }}</small>
      </label>

      <label class="checkbox">
        <input v-model="form.show_on_home" type="checkbox" />
        Show my profile on the home page
      </label>
      <small class="hint home-hint">
        People who visit Glitterbox will see a little card of your profile, and can click through to it. Your profile is
        public either way; this is about being featured.
      </small>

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
          <label v-for="item in seasonal" :key="item.pattern" class="pattern seasonal">
            <input v-model="form.theme.pattern" type="radio" name="pattern" :value="item.pattern" />
            <span class="glitterbox-profile swatch" :data-pattern="item.pattern" :style="themeStyle" />
            {{ item.emoji }} {{ item.name }}
          </label>
        </div>
        <div v-for="item in seasonal.filter((it) => it.competition)" :key="`for-${item.pattern}`" class="seasonal-hint">
          <small class="hint">
            {{ item.emoji }} <strong>{{ item.name }}</strong> is unlocked for the
            <Link :href="`/competitions/${item.slug}`">{{ item.competition }}</Link> competition. Try one of its colours:
          </small>
          <span class="palettes">
            <button
              v-for="palette in item.palettes"
              :key="palette.join()"
              type="button"
              class="palette"
              :title="`Accent ${palette[0]}, text ${palette[1]}, background ${palette[2]}`"
              @click="usePalette(palette, item.pattern)"
            >
              <span v-for="colour in palette" :key="colour" class="palette-colour" :style="{ background: colour }" />
            </button>
          </span>
        </div>

        <small v-for="message in themeErrors" :key="message" class="error">{{ message }}</small>

        <button type="button" class="link-button" @click="resetTheme">Reset theme</button>
      </fieldset>

      <fieldset class="theme widgets">
        <legend>Widgets</legend>

        <label>
          Mood
          <select v-model="form.mood">
            <option value="">No mood</option>
            <option v-for="(emoji, key) in moods" :key="key" :value="key">{{ key }} {{ emoji }}</option>
          </select>
        </label>

        <label>
          Now playing
          <input v-model="form.now_playing_url" type="url" placeholder="A YouTube or Spotify link" />
          <small v-if="nowPlayingService === 'unknown'" class="error">That doesn't look like a YouTube or Spotify link.</small>
          <small v-else-if="nowPlayingService" class="hint">✓ {{ nowPlayingService }}</small>
          <small v-if="form.errors.now_playing_url" class="error">{{ form.errors.now_playing_url[0] }}</small>
        </label>

        <label v-for="(label, key) in interest_labels" :key="key">
          {{ label }}
          <textarea v-model="form.interests[key]" rows="2" maxlength="500" />
        </label>

        <span class="field-label">Top 8</span>
        <TopFriendsPicker v-model="form.top_friend_usernames" :friends="friends" />
        <small v-if="form.errors.top_friend_usernames" class="error">{{ form.errors.top_friend_usernames[0] }}</small>

        <span class="field-label">Layout</span>
        <LayoutEditor
          v-model="form.layout"
          :templates="layout_templates"
          :widgets="widget_labels"
          :sections="section_labels"
        />
      </fieldset>

      <div class="actions">
        <button type="submit" class="button" :disabled="form.processing || !form.isDirty">Save</button>
        <span v-if="form.isDirty" class="hint">You have unsaved changes</span>
        <a :href="public_url" target="_blank">View your page ↗</a>
      </div>
    </form>

    <!-- The real profile page, from the preview host, in a sandboxed iframe. -->
    <aside class="preview" aria-label="Preview">
      <p class="preview-label">Preview</p>
      <form ref="previewForm" :action="preview_url" method="post" target="preview" hidden>
        <input type="hidden" name="username" :value="profile.username" />
        <input type="hidden" name="display_name" :value="form.display_name" />
        <input type="hidden" name="about_me" :value="form.about_me" />
        <input type="hidden" name="mood" :value="form.mood" />
        <input type="hidden" name="now_playing_url" :value="form.now_playing_url" />
        <input
          v-for="(value, key) in form.interests"
          :key="`interest-${key}`"
          type="hidden"
          :name="`interests[${key}]`"
          :value="value"
        />
        <input
          v-for="username in form.top_friend_usernames"
          :key="`top-${username}`"
          type="hidden"
          name="top_friend_usernames[]"
          :value="username"
        />
        <input type="hidden" name="layout[template]" :value="form.layout.template" />
        <template v-for="(widgets, section) in form.layout.sections" :key="section">
          <input
            v-for="widget in widgets"
            :key="`${section}-${widget}`"
            type="hidden"
            :name="`layout[sections][${section}][]`"
            :value="widget"
          />
        </template>
        <input
          v-for="(value, key) in form.theme"
          :key="key"
          type="hidden"
          :name="`theme[${key}]`"
          :value="value"
        />
      </form>
      <PreviewFrame name="preview" title="A preview of your profile" />
    </aside>
  </div>
</template>
