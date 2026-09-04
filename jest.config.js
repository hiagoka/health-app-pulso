module.exports = {
  preset: 'jest-expo',
  // supabase/functions/** é Deno, não Jest: seus *.test.ts usam specifiers
  // npm:/jsr: e o global `Deno` que o resolver do Jest não entende. Essa
  // pasta tem o próprio gate (`deno test`) — ver supabase/functions/generate-plan/deno.json.
  testPathIgnorePatterns: ['/node_modules/', '/.expo/', '/supabase/'],
};
