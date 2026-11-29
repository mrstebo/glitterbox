<script setup lang="ts">
import type { NameSpan } from '@/types/display-name'

// Draws a list of spans, and itself again for any spans inside them.
defineProps<{ spans: NameSpan[] }>()
</script>

<template>
  <template v-for="(span, index) in spans" :key="index">
    <template v-if="!span.classes.length">{{ span.text }}</template>
    <span v-else :class="span.classes">
      <template v-if="span.text !== undefined">{{ span.text }}</template>
      <NameSpans v-else :spans="span.children ?? []" />
    </span>
  </template>
</template>
