const { chromium } = require('playwright-core');
const { PNG } = require('pngjs');
(async () => {
  const browser = await chromium.launch({executablePath:process.env.CHROME, args:['--enable-unsafe-swiftshader','--use-angle=swiftshader','--no-sandbox']});
  const page = await browser.newPage({ viewport:{width:390,height:844}, hasTouch:true });
  page.on('console', msg => console.log(msg.type(),msg.text().slice(0,600)));
  page.on('pageerror', err => console.log(err.message));
  try {
    await page.goto('http://127.0.0.1:8080/index.html');
    await page.waitForFunction(() => window.knollReady === true, null, {timeout:90000});
    await page.waitForTimeout(1200);
    const image = PNG.sync.read(await page.screenshot({path:'first-frame.png'}));
    const shades = new Set();
    for (let y=180; y<660; y+=4) for(let x=40; x<350; x+=4) {
      const i=4*(y*image.width+x);
      shades.add(image.data.readUInt32BE(i));
    }
    console.log('Distinct scene colors:',shades.size);
    if (shades.size < 12) throw Error('First game frame looks blank');
  } finally {
    await page.screenshot({path:'first-frame.png',timeout:10000}).catch(()=>{});
    await browser.close();
  }
})().catch(error => { console.error(error); process.exitCode=1; });
