<script setup lang="ts">
import NameSpans from '@/components/NameSpans.vue'
import type { RichName } from '@/types/display-name'

defineProps<{ name: RichName }>()
</script>

<template>
  <span class="display-name">
    <!-- A span per letter would be read out letter by letter, so screen readers get the plain name. -->
    <template v-if="name.letters_split">
      <span aria-hidden="true"><NameSpans :spans="name.spans" /></span>
      <span class="dn-sr">{{ name.plain }}</span>
    </template>
    <NameSpans v-else :spans="name.spans" />
  </span>
</template>
