<script setup lang="ts">
// A box on the home page, the way social sites did them in 2006: a coloured
// title bar, a bevelled frame, and whatever goes inside. `tone` picks the
// title bar's colours.
withDefaults(defineProps<{ title: string; tone?: 'magenta' | 'cyan' | 'gold' | 'purple'; id?: string }>(), { tone: 'magenta' })
</script>

<template>
  <section :id="id" class="portal-box" :data-tone="tone">
    <header class="portal-box-title">
      <h2>{{ title }}</h2>
      <slot name="actions" />
    </header>
    <div class="portal-box-body"><slot /></div>
  </section>
</template>
