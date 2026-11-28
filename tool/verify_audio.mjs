// Real browser audio smoke test, no npm dependencies (Node 22+).
// Serve `flutter build web` on :8765 and start Chrome with
// --remote-debugging-port=9222 using normal autoplay restrictions.
import assert from 'node:assert/strict';

const url = process.env.GAME_URL ?? 'http://127.0.0.1:8765';
const chrome = process.env.CHROME_DEBUG_URL ?? 'http://127.0.0.1:9222';
const page = await (await fetch(`${chrome}/json/new?about:blank`, {method: 'PUT'})).json();
const socket = new WebSocket(page.webSocketDebuggerUrl);
await new Promise(resolve => socket.addEventListener('open', resolve, {once: true}));
let sequence = 0;
const pending = new Map();
const errors = [];
socket.addEventListener('message', event => {
  const message = JSON.parse(event.data);
  if (message.id) {
    pending.get(message.id)?.(message);
    pending.delete(message.id);
  } else if (message.method === 'Runtime.exceptionThrown') {
    errors.push(message.params.exceptionDetails.text);
  } else if (message.method === 'Runtime.consoleAPICalled') {
    const text = message.params.args.map(arg => arg.value ?? arg.description).join(' ');
    if (/Exception|GameAudio:|Error:/.test(text)) errors.push(text);
  } else if (message.method === 'Log.entryAdded' && message.params.entry.level === 'error') {
    errors.push(message.params.entry.text);
  }
});
function cdp(method, params = {}) {
  const id = ++sequence;
  return new Promise(resolve => {
    pending.set(id, resolve);
    socket.send(JSON.stringify({id, method, params}));
  });
}
const wait = ms => new Promise(resolve => setTimeout(resolve, ms));
async function evaluate(expression) {
  const response = await cdp('Runtime.evaluate', {expression, returnByValue: true});
  assert.ok(!response.result.exceptionDetails, JSON.stringify(response));
  return response.result.result.value;
}
async function move(x, y, buttons = 0) {
  await cdp('Input.dispatchMouseEvent', {type: 'mouseMoved', x, y, buttons});
}
async function press(x, y) {
  await cdp('Input.dispatchMouseEvent', {type: 'mousePressed', x, y, button: 'left', buttons: 1, clickCount: 1});
}
async function release(x, y) {
  await cdp('Input.dispatchMouseEvent', {type: 'mouseReleased', x, y, button: 'left', clickCount: 1});
}
async function click(x, y) { await press(x, y); await release(x, y); }
async function stroke(delay) {
  await press(689, 345);
  const moves = [];
  for (let y = 360; y <= 735; y += 15) {
    moves.push(move(689, y, 1));
    await wait(delay);
  }
  await Promise.all(moves);
}
async function snapshot(label) {
  const state = JSON.parse(await evaluate(`JSON.stringify(window.audioProbe.map(record => {
    const element = record.elements.at(-1);
    const output = record.outputs.at(-1);
    const data = new Float32Array(output?.fftSize ?? 0);
    output?.getFloatTimeDomainData(data);
    return {asset: element?.src.split('/').at(-1), state: record.context.state,
      paused: element?.paused, time: element?.currentTime, rate: element?.playbackRate,
      pitchCorrection: element?.preservesPitch, gain: record.gains.at(-1)?.gain.value,
      starts: record.starts, rms: Math.sqrt(data.reduce((sum, n) => sum + n*n, 0)/(data.length || 1))};
  }))`));
  console.log(label, JSON.stringify(state));
  return state;
}
const voice = (state, name) => state.find(record => record.asset === `${name}.wav`);

try {
  await cdp('Page.enable'); await cdp('Runtime.enable'); await cdp('Log.enable');
  await cdp('Emulation.setDeviceMetricsOverride', {width: 1448, height: 1086, deviceScaleFactor: 1, mobile: false});
  await cdp('Page.addScriptToEvaluateOnNewDocument', {source: `
    localStorage.setItem('flutter.duerum-proto', JSON.stringify(JSON.stringify({playerName: 'Audio Test'})));
    window.audioProbe = []; window.audioEvidence = [];
    // Measure on the audio-render thread. A main-thread timer can miss an
    // entire short register cue while Flutter is busy painting a debug frame.
    const meterURL = URL.createObjectURL(new Blob([
      'registerProcessor("output-meter", class extends AudioWorkletProcessor {' +
      'constructor(){super();this.frames=0;this.peak=0;}' +
      'process(inputs){const samples=inputs[0]?.[0];if(samples){let sum=0;' +
      'for(const n of samples)sum+=n*n;' +
      'this.peak=Math.max(this.peak,Math.sqrt(sum/samples.length));' +
      'this.frames+=samples.length;if(this.frames>=2048){' +
      'if(this.peak>.001)this.port.postMessage(this.peak);' +
      'this.frames=0;this.peak=0;}}return true;}});'
    ], {type:'application/javascript'}));
    const NativeContext = window.AudioContext;
    window.AudioContext = class extends NativeContext {
      constructor(...args) {super(...args); window.audioProbe.push({context:this,elements:[],gains:[],outputs:[],starts:0,meterReady:this.audioWorklet.addModule(meterURL)});}
      createMediaElementSource(element) {
        const record = window.audioProbe.find(record => record.context === this);
        record.elements.push(element);
        element.addEventListener('play', () => {
          record.starts++;
          setTimeout(() => {
            const analyser = record.outputs.at(-1);
            const data = new Float32Array(analyser?.fftSize ?? 0);
            analyser?.getFloatTimeDomainData(data);
            window.audioEvidence.push({asset:element.src.split('/').at(-1),
              rms:Math.sqrt(data.reduce((s,n)=>s+n*n,0)/(data.length||1)),
              gain:record.gains.at(-1)?.gain.value, at:performance.now()});
          },100);
        });
        return super.createMediaElementSource(element);
      }
      createGain() {
        const record = window.audioProbe.find(record => record.context === this);
        const gain = super.createGain(); const analyser = this.createAnalyser();
        analyser.fftSize = 2048; gain.connect(analyser);
        const element = record.elements.at(-1);
        record.meterReady.then(() => {
          const meter = new AudioWorkletNode(this, 'output-meter');
          gain.connect(meter); meter.connect(this.destination);
          meter.port.onmessage = event => {
            const asset = element.src.split('/').at(-1);
            const existing = window.audioEvidence.find(entry => entry.asset === asset);
            if (existing) existing.rms = Math.max(existing.rms, event.data);
            else window.audioEvidence.push({asset,rms:event.data,gain:gain.gain.value,at:performance.now()});
          };
        });
        record.gains.push(gain); record.outputs.push(analyser); return gain;
      }
    };`});
  await cdp('Page.navigate', {url});
  await wait(7000);
  let state = await snapshot('BEFORE_GESTURE');
  assert.equal(state.length, 5, 'All five production voices must load');
  assert.ok(state.every(record => record.paused && record.gain === 0));
  await click(900, 500); await wait(1200);
  state = await snapshot('UNLOCKED');
  assert.ok(voice(state, 'grill_ambient').rms > .001, 'Real ambience output must be nonzero');
  await move(689, 350); await wait(600);
  state = await snapshot('HOVER_SILENT');
  const idle = voice(state, 'knife_cutting');
  assert.equal(idle.paused, true); assert.equal(idle.gain, 0);

  await stroke(20);
  state = await snapshot('CUTTING');
  const cutting = voice(state, 'knife_cutting');
  assert.ok(cutting.rate >= .965 && cutting.rate <= 1.035);
  assert.ok(cutting.rms > .002, 'Supplied sawing recording must produce real output');
  assert.ok(cutting.gain > idle.gain);
  assert.equal(cutting.pitchCorrection, false);
  assert.equal(cutting.starts, idle.starts + 1, 'Only one loop onset per continuous cutting gesture');
  await release(689, 735); await wait(300);
  state = await snapshot('RELEASED_SILENT');
  assert.equal(voice(state, 'knife_cutting').gain, 0);
  assert.equal(voice(state, 'knife_cutting').paused, true);
  await move(900, 500); await wait(600);
  state = await snapshot('HIDDEN');
  assert.equal(voice(state, 'knife_cutting').paused, true);
  assert.equal(voice(state, 'knife_cutting').gain, 0);

  // UI positions are at the fixed desktop viewport above.
  await click(765, 1015); await wait(250);
  state = await snapshot('MUTED');
  assert.ok(state.every(record => record.paused && record.gain === 0));
  await click(765, 1015); await wait(350);
  state = await snapshot('UNMUTED');
  assert.ok(voice(state, 'grill_ambient').rms > .001);
  assert.equal(voice(state, 'knife_cutting').paused, true);

  // Spaced strokes reach fresh faces of the rotating spit. Positive reactions
  // are intentionally probabilistic in production; allow several outcomes.
  for (let attempt = 0; attempt < 12; attempt++) {
    const evidence = await evaluate('window.audioEvidence');
    if (evidence.some(event => event.asset === 'customer_positive.wav' && event.rms > .001)) break;
    await stroke(20); await release(689, 735); await move(900, 500);
    await wait(1200);
  }
  // Immediate repeated full strokes remove already-browned cells faster than
  // the spit rotates/cooks, producing a real raw penalty, not synthetic contact.
  for (let attempt = 0; attempt < 60; attempt++) {
    const evidence = await evaluate('window.audioEvidence');
    const heard = name => evidence.some(event => event.asset === `${name}.wav` && event.rms > .001);
    if (heard('customer_positive') && heard('customer_negative') && heard('sale')) break;
    await press(689, 345); await move(689, 735, 1);
    await release(689, 735); await move(900, 500);
    await wait(60);
  }
  const evidence = await evaluate('window.audioEvidence');
  console.log('PLAYBACK_EVIDENCE', JSON.stringify(Object.fromEntries(
    [...new Set(evidence.map(event => event.asset))].map(asset =>
      [asset, {peakRms: Math.max(...evidence.filter(event => event.asset === asset).map(event => event.rms))}])
  )));
  for (const name of ['grill_ambient', 'knife_cutting', 'customer_positive', 'customer_negative', 'sale']) {
    assert.ok(evidence.some(event => event.asset === `${name}.wav` && event.rms > .001), `Actual output missing: ${name}`);
  }
  await click(970, 1015); await click(970, 1015); await wait(350);
  state = await snapshot('RESTARTED');
  assert.ok(voice(state, 'grill_ambient').rms > .001);
  assert.equal(voice(state, 'knife_cutting').paused, true);
  assert.ok(state.filter(record => record.asset?.startsWith('customer_')).every(record => record.paused));
  assert.deepEqual(errors, [], 'Browser runtime must have no audio or app errors');
  console.log('PASS: supplied recordings, silent hover/release, cutting fade, no per-slice restart, mute, and gameplay reactions');
} catch (error) {
  console.error('BROWSER_ERRORS', JSON.stringify(errors));
  throw error;
} finally {
  socket.close(); await fetch(`${chrome}/json/close/${page.id}`);
}
