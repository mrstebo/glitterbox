<script setup lang="ts">
import { computed } from 'vue'

export type Layout = { template: string; sections: Record<string, string[]> }
type Template = { label: string; sections: string[] }

// Two-way bound to the parent's form with v-model. It's always replaced with a
// new object, never changed in place, so the parent sees every change cleanly.
const layout = defineModel<Layout>({ required: true })

const props = defineProps<{
  templates: Record<string, Template>
  widgets: Record<string, string>
  sections: Record<string, string>
}>()

const placed = computed(() => Object.values(layout.value.sections).flat())
const hidden = computed(() => Object.keys(props.widgets).filter((widget) => !placed.value.includes(widget)))
const sectionsInTemplate = computed(() => props.templates[layout.value.template]?.sections ?? ['main'])

function update(sections: Record<string, string[]>, template = layout.value.template) {
  layout.value = { template, sections }
}

function copySections() {
  return Object.fromEntries(Object.entries(layout.value.sections).map(([key, list]) => [key, [...list]]))
}

function chooseTemplate(template: string) {
  const current = copySections()
  const sections = Object.fromEntries(props.templates[template].sections.map((key) => [key, current[key] ?? []]))
  // Widgets in a section the new template doesn't have move into the main one.
  for (const [key, list] of Object.entries(current)) {
    if (!(key in sections)) sections.main.push(...list)
  }
  update(sections, template)
}

function move(section: string, index: number, by: number) {
  const sections = copySections()
  const list = sections[section]
  const to = index + by
  if (to < 0 || to >= list.length) return
  ;[list[index], list[to]] = [list[to], list[index]]
  update(sections)
}

function moveTo(widget: string, from: string, to: string) {
  const sections = copySections()
  sections[from] = sections[from].filter((w) => w !== widget)
  sections[to] = [...(sections[to] ?? []), widget]
  update(sections)
}

function hide(widget: string, from: string) {
  const sections = copySections()
  sections[from] = sections[from].filter((w) => w !== widget)
  update(sections)
}

function show(widget: string) {
  const sections = copySections()
  sections.main = [...(sections.main ?? []), widget]
  update(sections)
}
</script>

<template>
  <div class="layout-editor">
    <div class="templates" role="radiogroup" aria-label="Layout">
      <label v-for="(template, key) in templates" :key="key" class="template">
        <input
          type="radio"
          name="layout-template"
          :value="key"
          :checked="layout.template === key"
          @change="chooseTemplate(String(key))"
        />
        <span class="template-diagram" :data-template="key" aria-hidden="true"><i /><i /></span>
        {{ template.label }}
      </label>
    </div>

    <div v-for="section in sectionsInTemplate" :key="section" class="section">
      <span class="field-label">{{ sections[section] }}</span>
      <TransitionGroup tag="ol" name="widget" class="widget-list">
        <li v-for="(widget, index) in layout.sections[section]" :key="widget">
          <span class="widget-name">{{ widgets[widget] }}</span>
          <button type="button" :aria-label="`Move ${widgets[widget]} up`" @click="move(section, index, -1)">↑</button>
          <button type="button" :aria-label="`Move ${widgets[widget]} down`" @click="move(section, index, 1)">↓</button>
          <button
            v-for="other in sectionsInTemplate.filter((s) => s !== section)"
            :key="other"
            type="button"
            @click="moveTo(widget, section, other)"
          >
            → {{ sections[other] }}
          </button>
          <button type="button" @click="hide(widget, section)">Hide</button>
        </li>
      </TransitionGroup>
      <p v-if="!layout.sections[section]?.length" class="hint">Nothing here yet.</p>
    </div>

    <div v-if="hidden.length" class="section">
      <span class="field-label">Hidden</span>
      <TransitionGroup tag="ul" name="widget" class="widget-list">
        <li v-for="widget in hidden" :key="widget">
          <span class="widget-name">{{ widgets[widget] }}</span>
          <button type="button" @click="show(widget)">Show</button>
        </li>
      </TransitionGroup>
    </div>
  </div>
</template>
