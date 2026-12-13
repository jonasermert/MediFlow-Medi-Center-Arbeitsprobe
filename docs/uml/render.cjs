// Build the README images on a fixed canvas, independent of the reader's theme.
const { readFileSync, readdirSync, writeFileSync } = require('node:fs');
const { dirname, join } = require('node:path');
const { chromium } = require('playwright');
const { optimize } = require('svgo');
const theme = require('./theme.json');

async function render() {
  const browser = await chromium.launch({ executablePath: process.env.CHROMIUM_PATH });
  try {
    const page = await browser.newPage({ viewport: { width: 1600, height: 1200 } });
    await page.route('**/*', route => route.abort());
    const dist = dirname(require.resolve('mermaid/package.json'));
    await page.addScriptTag({ path: join(dist, 'dist', 'mermaid.min.js') });
    await page.evaluate(config => {
      mermaid.initialize({ ...config, startOnLoad: false, securityLevel: 'strict' });
    }, theme);

    for (const file of readdirSync(__dirname).filter(n => n.endsWith('.mmd')).sort()) {
      const source = readFileSync(join(__dirname, file), 'utf8');
      const svg = await page.evaluate(async source => {
        const { svg } = await mermaid.render('mediflow', source);
        document.body.innerHTML = svg;
        await document.fonts.ready;
        const root = document.querySelector('svg');
        const box = root.viewBox.baseVal;
        const rect = (bounds, colour, padX, padY) => {
          const r = document.createElementNS(root.namespaceURI, 'rect');
          r.setAttribute('x', bounds.x - padX);
          r.setAttribute('y', bounds.y - padY);
          r.setAttribute('width', bounds.width + 2 * padX);
          r.setAttribute('height', bounds.height + 2 * padY);
          r.setAttribute('fill', colour);
          return r;
        };
        root.prepend(rect(box, '#FFFFFF', 0, 0));
        root.style.backgroundColor = '#FFFFFF';

        // Mermaid 11.12 emits invalid style prefixes on ER connectors and
        // alternates blue and white rows even with white entity text.
        if (source.trimStart().startsWith('erDiagram')) {
          for (const edge of root.querySelectorAll('path[style^="undefined"]')) {
            edge.setAttribute('style', edge.getAttribute('style').replace(/^(undefined[; ]*)+/, ''));
          }
          for (const row of root.querySelectorAll('.row-rect-odd path[fill]:not([fill="none"])')) {
            row.setAttribute('fill', '#104880');
          }
        }

        // Mark only the response label, leaving arrows and lifelines on white.
        const colours = { success: '#066448', failure: '#A1293A' };
        for (const [, kind, label] of source.matchAll(/%% (success|failure)\n\s*\w+-+>>\w+: ([^\n]+)/g)) {
          const matches = [...root.querySelectorAll('text.messageText')]
            .filter(el => el.textContent.trim() === label.trim());
          if (matches.length !== 1) throw new Error('Ambiguous response label ' + label);
          const text = matches[0];
          const badge = rect(text.getBBox(), colours[kind], 7, 2);
          badge.setAttribute('rx', 4);
          text.before(badge);
          text.style.setProperty('fill', '#FFFFFF', 'important');
        }
        if (root.querySelector('script, foreignObject, image')) {
          throw new Error('Expected a standalone SVG with native text');
        }
        return new XMLSerializer().serializeToString(root);
      }, source);
      // Keep the viewBox and readable label text while simplifying generated paths.
      // Mermaid styles the label backgrounds and actor lines by element type.
      const compact = optimize(svg, {
        floatPrecision: 2,
        plugins: [{
          name: 'preset-default',
          params: { overrides: { convertShapeToPath: false } },
        }],
      });
      writeFileSync(join(__dirname, file.replace(/\.mmd$/, '.svg')), compact.data + '\n');
      console.log(file);
    }
  } finally {
    await browser.close();
  }
}

render().catch(error => {
  console.error(error);
  process.exitCode = 1;
});
