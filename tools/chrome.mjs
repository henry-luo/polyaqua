import puppeteer from 'puppeteer-core';
import {serve} from './serve.mjs';
export async function chrome(work) {
  const http = await serve();
  let browser;
  try {
    browser = await puppeteer.launch({
      executablePath:process.env.CHROME || '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome',
      headless:true, args:['--enable-unsafe-swiftshader','--enable-webgl','--disable-dev-shm-usage']
    });
    const page = await browser.newPage();
    page.on('pageerror', e=>console.error(e.message));
    page.on('console', msg=>{if(msg.type()==='error') console.error(msg.text().slice(0,1200))});
    return await work(page, 'http://127.0.0.1:'+http.address().port+'/');
  } finally {
    await browser?.close();
    http.close();
  }
}
