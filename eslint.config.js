const expoConfig = require('eslint-config-expo/flat');
const prettierConfig = require('eslint-config-prettier');

module.exports = [
  ...expoConfig,
  prettierConfig,
  {
    // supabase/functions/** é Deno, não npm/RN: tem toolchain própria
    // (deno.json com deno fmt/lint/check/test — ver README da função). O
    // eslint deste projeto não resolve specifiers npm:/jsr:, o global `Deno`
    // nem as importações do domínio compartilhado com extensão `.ts`.
    ignores: ['dist/*', 'node_modules/*', '.maestri/*', 'supabase/**'],
  },
];
