/**
 * Copies the Privacy Policy and Terms of Service from the Admin Panel (the
 * public /privacy and /terms pages) into the app, so the app shows the same
 * text in its own screens without opening a website.
 *
 *   npx tsx Development/Mingler/tool/sync_legal.ts
 *
 * Run it whenever Development/Admin/src/app/modules/legal/content changes.
 */
import { writeFileSync } from 'node:fs'
import { dirname, join } from 'node:path'
import { fileURLToPath } from 'node:url'
import { PRIVACY_POLICY } from '../../Admin/src/app/modules/legal/content/privacyPolicy'
import { TERMS_OF_SERVICE } from '../../Admin/src/app/modules/legal/content/termsOfService'

const out = join(dirname(fileURLToPath(import.meta.url)), '..', 'assets', 'legal')
for (const [file, doc] of [
  ['privacy.json', PRIVACY_POLICY],
  ['terms.json', TERMS_OF_SERVICE],
] as const) {
  writeFileSync(join(out, file), `${JSON.stringify(doc, null, 2)}\n`)
  console.log(`wrote assets/legal/${file}: ${doc.sections.length} sections`)
}
