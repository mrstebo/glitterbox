<script setup lang="ts">
import { nextTick, useTemplateRef } from 'vue'

// The display name, with buttons for Messenger Plus! codes. Each button wraps
// whatever's selected (or drops an empty pair at the cursor). The preview
// shows what it looks like: the codes are only ever read on the server.
const name = defineModel<string>({ required: true })
defineProps<{ errors?: string[] }>()

const input = useTemplateRef<HTMLInputElement>('input')

const COLOURS = ['white', 'black', 'navy', 'green', 'red', 'maroon', 'purple', 'orange', 'yellow', 'lime', 'teal', 'aqua', 'blue', 'pink', 'grey', 'silver']
const STYLES = [
  { code: 'b', label: 'B', title: 'Bold' },
  { code: 'i', label: 'I', title: 'Italic' },
  { code: 'u', label: 'U', title: 'Underline' },
  { code: 's', label: 'S', title: 'Strike through' },
]
const ANIMATIONS = ['wave', 'rainbow', 'glow', 'bounce', 'shake', 'blink']

async function wrap(open: string, close: string) {
  const field = input.value
  if (!field) return
  const start = field.selectionStart ?? name.value.length
  const end = field.selectionEnd ?? start
  const text = name.value
  name.value = text.slice(0, start) + open + text.slice(start, end) + close + text.slice(end)

  // Put the selection back around the same text, now inside the codes.
  await nextTick()
  field.focus()
  field.setSelectionRange(start + open.length, end + open.length)
}
</script>

<template>
  <div class="display-name-field">
    <label>
      Display name
      <input ref="input" v-model="name" maxlength="200" required />
    </label>

    <div class="name-codes" role="toolbar" aria-label="Display name codes">
      <div class="name-colours">
        <button
          v-for="(colour, index) in COLOURS"
          :key="colour"
          type="button"
          :class="['name-swatch', 'display-name', `dn-c${index}`]"
          :title="`${colour}: [c=${index}]`"
          :aria-label="colour"
          @click="wrap(`[c=${index}]`, '[/c]')"
        />
      </div>
      <div class="name-styles">
        <button v-for="style in STYLES" :key="style.code" type="button" :class="`dn-${style.code}`" :title="style.title" @click="wrap(`[${style.code}]`, `[/${style.code}]`)">
          {{ style.label }}
        </button>
        <button v-for="animation in ANIMATIONS" :key="animation" type="button" @click="wrap(`[${animation}]`, `[/${animation}]`)">
          {{ animation }}
        </button>
      </div>
    </div>

    <small class="hint">
      Select some of your name and pick a colour, a style or an animation. For a gradient, end a colour with another one:
      <code>[c=4]Stebo[/c=12]</code>. To start an animation later, give it a delay in tenths of a second:
      <code>[wave=5]</code>. Codes can go inside each other, up to four deep, with up to four animations.
    </small>
    <small v-for="message in errors ?? []" :key="message" class="error">{{ message }}</small>
  </div>
</template>
