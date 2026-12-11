// Compiles a dart2wasm-generated main module from `source` which can then
// be instantiated via the `instantiate` method.
//
// `source` needs to be a `Response` object (or promise thereof) e.g. created
// via the `fetch()` JS API.
export async function compileStreaming(source) {
  const builtins = {builtins: ['js-string'], importedStringConstants: ''};
  return new CompiledApp(
      await _compileStreaming(source, builtins), builtins);
}

// Compiles a dart2wasm-generated wasm module from `bytes` which is then
// instantiable via the `instantiate` method.
export async function compile(bytes) {
  const builtins = {builtins: ['js-string'], importedStringConstants: ''};
  return new CompiledApp(await WebAssembly.compile(bytes, builtins), builtins);
}

let _isCompileStreamingSupported;
async function _compileStreaming(source, builtins) {
  _isCompileStreamingSupported ??= WebAssembly.compileStreaming(
    new Response(
      new Uint8Array([0,97,115,109,1,0,0,0,1,4,1,96,0,0,2,23,1,14,119,97,115,109,58,106,115,45,115,116,114,105,110,103,4,99,97,115,116,0,0]),
      {headers: {'Content-Type': 'application/wasm'}},
    ),
    builtins,
  ).then(() => false, (e) => e instanceof WebAssembly.CompileError);
  if (await _isCompileStreamingSupported) {
    return WebAssembly.compileStreaming(source, builtins);
  }
  return WebAssembly.compile(await (await source).arrayBuffer(), builtins);
}

class CompiledApp {
  constructor(module, builtins) {
    this.module = module;
    this.builtins = builtins;
  }

  // The second argument is an options object containing:
  // `loadDeferredModules` is a JS function that takes an array of module names
  //   matching wasm files produced by the dart2wasm compiler. It also takes a
  //   callback that should be invoked for each loaded module with 2 arguments:
  //   (1) the module name, (2) the loaded module in a format supported by
  //   `WebAssembly.compile` or `WebAssembly.compileStreaming`. The callback
  //   returns a Promise that resolves when the module is instantiated.
  //   loadDeferredModules should return a Promise that resolves when all the
  //   modules have been loaded and the callback promises have resolved.
  // `loadDeferredId` is a JS function that takes load ID produced by the
  //   compiler when the `use-load-ids` option is passed. Each load ID maps to
  //   one or more wasm files as specified in the emitted JSON file. It also
  //   takes a callback that should be invoked for each loaded module with 2
  //   arguments: (1) the module name, (2) the loaded module in a format
  //   supported by `WebAssembly.compile` or `WebAssembly.compileStreaming`.
  //   The callback returns a Promise that resolves when the module is
  //   instantiated.
  //   loadDeferredId should return a Promise that resolves when all the
  //   modules have been loaded and the callback promises have resolved.
  async instantiate(additionalImports, {loadDeferredModules, loadDeferredId} = {}) {
    let dartInstance;

    // Prints to the console
    function printToConsole(value) {
      if (typeof dartPrint == "function") {
        dartPrint(value);
        return;
      }
      if (typeof console == "object" && typeof console.log != "undefined") {
        console.log(value);
        return;
      }
      if (typeof print == "function") {
        print(value);
        return;
      }

      throw "Unable to print message: " + value;
    }

    // A special symbol attached to functions that wrap Dart functions.
    const jsWrappedDartFunctionSymbol = Symbol("JSWrappedDartFunction");

    function finalizeWrapper(dartFunction, wrapped) {
      wrapped.dartFunction = dartFunction;
      wrapped[jsWrappedDartFunctionSymbol] = true;
      return wrapped;
    }

    // Imports
    const dart2wasm = {
            AB: x0 => new Uint8Array(x0),
      AC: (o, start, length) => new Uint16Array(o.buffer, o.byteOffset + start, length),
      AD: x0 => x0.target,
      AE: f => f.dartFunction,
      AF: x0 => x0.key,
      AG: x0 => x0.state,
      AH: (x0,x1) => x0.createEvent(x1),
      AI: () => Date.now(),
      AJ: x0 => x0.name,
      AK: x0 => x0.metaKey,
      B: s => printToConsole(s),
      BB: x0 => new Uint8ClampedArray(x0),
      BC: (o, start, length) => new Int16Array(o.buffer, o.byteOffset + start, length),
      BD: x0 => x0.clientY,
      BE: (wasmFunction,f) => finalizeWrapper(f, function(x0) { return wasmFunction(f,arguments.length,x0) }),
      BF: x0 => x0.identifier,
      BG: x0 => x0.hash,
      BH: (x0,x1,x2,x3) => x0.initEvent(x1,x2,x3),
      BI: (x0,x1,x2) => x0.insertBefore(x1,x2),
      BJ: x0 => x0.statusText,
      BK: x0 => x0.altKey,
      C: Function.prototype.call.bind(Number.prototype.toString),
      CB: x0 => new Int16Array(x0),
      CC: (o, start, length) => new Uint8ClampedArray(o.buffer, o.byteOffset + start, length),
      CD: x0 => x0.clientX,
      CE: (wasmFunction,f) => finalizeWrapper(f, function(x0,x1) { return wasmFunction(f,arguments.length,x0,x1) }),
      CF: x0 => x0.touches,
      CG: x0 => x0.state,
      CH: x0 => x0.readText(),
      CI: x0 => x0.id,
      CJ: x0 => x0.url,
      CK: x0 => x0.ctrlKey,
      D: Function.prototype.call.bind(BigInt.prototype.toString),
      DB: x0 => new Uint16Array(x0),
      DC: (o, start, length) => new Uint8Array(o.buffer, o.byteOffset + start, length),
      DD: (x0,x1,x2) => x0.addEventListener(x1,x2),
      DE: (p, s, f) => p.then(s, (e) => f(e, e === undefined)),
      DF: x0 => x0.pressure,
      DG: (x0,x1) => x0.go(x1),
      DH: x0 => x0.clipboard,
      DI: x0 => x0.offsetHeight,
      DJ: x0 => x0.status,
      DK: x0 => x0.isComposing,
      E: (exn) => {
        let stackString = exn.toString();
        let frames = stackString.split('\n');
        let drop = 4;
        if (frames[0].startsWith('Error')) {
            drop += 1;
        }
        return frames.slice(drop).join('\n');
      },
      EB: (jsArray, jsArrayOffset, wasmArray, wasmArrayOffset, length) => {
        const getValue = dartInstance.exports.$wasmI16ArrayGet;
        for (let i = 0; i < length; i++) {
          jsArray[jsArrayOffset + i] = getValue(wasmArray, wasmArrayOffset + i);
        }
      },
      EC: (o, start, length) => new Int8Array(o.buffer, o.byteOffset + start, length),
      ED: (x0,x1,x2) => x0.setAttribute(x1,x2),
      EE: (o, i) => o[i],
      EF: x0 => x0.tiltY,
      EG: (x0,x1) => x0.querySelectorAll(x1),
      EH: (x0,x1) => x0.writeText(x1),
      EI: x0 => x0.offsetWidth,
      EJ: x0 => x0.cancel(),
      EK: x0 => x0.code,
      F: () => new Error().stack,
      FB: x0 => new Int32Array(x0),
      FC: (x0,x1) => x0.querySelector(x1),
      FD: (x0,x1) => x0.closest(x1),
      FE: o => o.length,
      FF: x0 => x0.tiltX,
      FG: (x0,x1) => x0.requestAnimationFrame(x1),
      FH: x0 => x0.unlock(),
      FI: x0 => x0.stopPropagation(),
      FJ: x0 => x0.getReader(),
      FK: x0 => x0.repeat,
      G: s => JSON.stringify(s),
      GB: (jsArray, jsArrayOffset, wasmArray, wasmArrayOffset, length) => {
        const getValue = dartInstance.exports.$wasmI32ArrayGet;
        for (let i = 0; i < length; i++) {
          jsArray[jsArrayOffset + i] = getValue(wasmArray, wasmArrayOffset + i);
        }
      },
      GC: (x0,x1) => x0.item(x1),
      GD: (ms, c) =>
      setTimeout(() => dartInstance.exports.$invokeCallback(c),ms),
      GE: o => {
        if (o === undefined) return 1;
        var type = typeof o;
        if (type === 'boolean') return 2;
        if (type === 'number') return 3;
        if (type === 'string') return 4;
        if (o instanceof Array) return 5;
        if (ArrayBuffer.isView(o)) {
          if (o instanceof Int8Array) return 6;
          if (o instanceof Uint8Array) return 7;
          if (o instanceof Uint8ClampedArray) return 8;
          if (o instanceof Int16Array) return 9;
          if (o instanceof Uint16Array) return 10;
          if (o instanceof Int32Array) return 11;
          if (o instanceof Uint32Array) return 12;
          if (o instanceof Float32Array) return 13;
          if (o instanceof Float64Array) return 14;
          if (o instanceof DataView) return 15;
        }
        if (o instanceof ArrayBuffer) return 16;
        // Feature check for `SharedArrayBuffer` before doing a type-check.
        if (globalThis.SharedArrayBuffer !== undefined &&
            o instanceof SharedArrayBuffer) {
            return 17;
        }
        if (o instanceof Promise) return 18;
        return 19;
      },
      GF: x0 => x0.pointerType,
      GG: (wasmFunction,f) => finalizeWrapper(f, function(x0) { return wasmFunction(f,arguments.length,x0) }),
      GH: (x0,x1) => x0.lock(x1),
      GI: x0 => x0.disabled,
      GJ: x0 => x0.read(),
      GK: (wasmFunction,f) => finalizeWrapper(f, function(x0) { return wasmFunction(f,arguments.length,x0) }),
      H: Function.prototype.call.bind(Number.prototype.toString),
      HB: x0 => new Uint32Array(x0),
      HC: x0 => x0.length,
      HD: (handle) => clearTimeout(handle),
      HE: x0 => x0.language,
      HF: x0 => x0.pointerId,
      HG: x0 => x0.now(),
      HH: x0 => x0.orientation,
      HI: (x0,x1) => { x0.min = x1 },
      HJ: x0 => x0.value,
      HK: x0 => x0.userAgent,
      I: Function.prototype.call.bind(String.prototype.indexOf),
      IB: x0 => new Float32Array(x0),
      IC: (x0,x1) => x0.querySelectorAll(x1),
      ID: x0 => x0.maxTouchPoints,
      IE: (x0,x1,x2,x3) => x0.register(x1,x2,x3),
      IF: x0 => x0.getCoalescedEvents(),
      IG: x0 => x0.performance,
      IH: (x0,x1) => x0.querySelector(x1),
      II: (x0,x1) => { x0.max = x1 },
      IJ: x0 => x0.done,
      IK: x0 => x0.navigator,
      J: (s, p, i) => s.lastIndexOf(p, i),
      JB: (jsArray, jsArrayOffset, wasmArray, wasmArrayOffset, length) => {
        const getValue = dartInstance.exports.$wasmF32ArrayGet;
        for (let i = 0; i < length; i++) {
          jsArray[jsArrayOffset + i] = getValue(wasmArray, wasmArrayOffset + i);
        }
      },
      JC: (x0,x1) => x0.getAttribute(x1),
      JD: x0 => x0.platform,
      JE: () => globalThis.window.FinalizationRegistry,
      JF: s => s.trimLeft(),
      JG: (d, digits) => d.toFixed(digits),
      JH: (x0,x1) => { x0.title = x1 },
      JI: (x0,x1) => { x0.disabled = x1 },
      JJ: x0 => x0.body,
      JK: () => globalThis.window,
      K: (exn) => {
        if (exn instanceof Error) {
          return exn.stack;
        } else {
          return null;
        }
      },
      KB: x0 => new Float64Array(x0),
      KC: x0 => x0.remove(),
      KD: s => new Date(s * 1000).getTimezoneOffset() * 60,
      KE: (wasmFunction,f) => finalizeWrapper(f, function(x0) { return wasmFunction(f,arguments.length,x0) }),
      KF: (x0,x1) => x0[x1],
      KG: x0 => x0.maxHeight,
      KH: (x0,x1) => x0.vibrate(x1),
      KI: (x0,x1) => { x0.scrollLeft = x1 },
      KJ: x0 => x0.headers,
      KK: x0 => x0.extraAssets,
      L: o => o === undefined,
      LB: (jsArray, jsArrayOffset, wasmArray, wasmArrayOffset, length) => {
        const getValue = dartInstance.exports.$wasmF64ArrayGet;
        for (let i = 0; i < length; i++) {
          jsArray[jsArrayOffset + i] = getValue(wasmArray, wasmArrayOffset + i);
        }
      },
      LC: (x0,x1) => x0.appendChild(x1),
      LD: Date.now,
      LE: x0 => new window.FinalizationRegistry(x0),
      LF: x0 => x0.index,
      LG: x0 => x0.maxWidth,
      LH: x0 => x0.arrayBuffer(),
      LI: (x0,x1) => { x0.spellcheck = x1 },
      LJ: x0 => x0.signal,
      LK: x0 => x0.fontManifest,
      M: o => String(o),
      MB: x0 => new ArrayBuffer(x0),
      MC: (x0,x1) => x0.append(x1),
      MD: (x0,x1) => x0.contains(x1),
      ME: (x0,x1) => x0.unregister(x1),
      MF: (x0,x1) => x0.exec(x1),
      MG: x0 => x0.minHeight,
      MH: o => {
        if (o === null || o === undefined) return 0;
        if (o instanceof ArrayBuffer) return 1;
        if (globalThis.SharedArrayBuffer !== undefined &&
            o instanceof SharedArrayBuffer) {
          return 2;
        }
        return 3;
      },
      MI: (x0,x1) => { x0.disabled = x1 },
      MJ: x0 => x0.close(),
      MK: x0 => x0.assetManifest,
      N: () => globalThis.Promise.resolve(),
      NB: (x0,x1,x2) => new Uint8Array(x0,x1,x2),
      NC: (x0,x1,x2,x3) => x0.setProperty(x1,x2,x3),
      ND: (decoder, codeUnits) => decoder.decode(codeUnits),
      NE: x0 => x0.preventDefault(),
      NF: s => s.toUpperCase(),
      NG: x0 => x0.minWidth,
      NH: x0 => x0.status,
      NI: (a, i) => a.splice(i, 1),
      NJ: x0 => x0.height,
      NK: x0 => x0.buildConfig,
      O: (x0,x1) => x0.then(x1),
      OB: (x0,x1,x2) => new DataView(x0,x1,x2),
      OC: x0 => x0.style,
      OD: () => new TextDecoder("utf-8", {fatal: true}),
      OE: x0 => x0.parent,
      OF: x0 => x0.length,
      OG: (x0,x1) => x0.removeProperty(x1),
      OH: (x0,x1) => x0.fetch(x1),
      OI: a => a.pop(),
      OJ: x0 => x0.width,
      OK: x0 => x0.length,
      P: (c) =>
      queueMicrotask(() => dartInstance.exports.$invokeCallback(c)),
      PB: (o, p) => o[p],
      PC: x0 => x0.debugShowSemanticsNodes,
      PD: () => new TextDecoder("utf-8", {fatal: false}),
      PE: x0 => x0.timeStamp,
      PF: x0 => x0.flags,
      PG: (x0,x1) => x0.add(x1),
      PH: x0 => x0.content,
      PI: x0 => new WeakRef(x0),
      PJ: (x0,x1,x2,x3,x4,x5) => x0.createImageBitmap(x1,x2,x3,x4,x5),
      PK: x0 => x0.getReader(),
      Q: (x0,x1) => x0.didCreateEngineInitializer(x1),
      QB: (o) => new DataView(o.buffer, o.byteOffset, o.byteLength),
      QC: o => o,
      QD: (a, i, v) => a[i] = v,
      QE: (x0,x1) => x0.hasAttribute(x1),
      QF: (a, s) => a.join(s),
      QG: x0 => x0.data,
      QH: x0 => x0.document,
      QI: x0 => x0.deref(),
      QJ: (x0,x1) => x0.createImageBitmap(x1),
      QK: x0 => x0.value,
      R: (wasmFunction,f) => finalizeWrapper(f, function(x0) { return wasmFunction(f,arguments.length,x0) }),
      RB: Function.prototype.call.bind(Object.getOwnPropertyDescriptor(DataView.prototype, 'byteLength').get),
      RC: o => {
        if (o === undefined || o === null) return 0;
        if (typeof o === 'boolean') return 1;
        return 2;
      },
      RD: (jsArray, jsArrayOffset, wasmArray, wasmArrayOffset, length) => {
        const setValue = dartInstance.exports.$wasmI8ArraySet;
        for (let i = 0; i < length; i++) {
          setValue(wasmArray, wasmArrayOffset + i, jsArray[jsArrayOffset + i]);
        }
      },
      RE: x0 => x0.type,
      RF: (x0,x1) => x0.error(x1),
      RG: (x0,x1) => x0.removeAttribute(x1),
      RH: () => typeof dartUseDateNowForTicks !== "undefined",
      RI: () => globalThis.WeakRef,
      RJ: x0 => new Blob(x0),
      RK: x0 => x0.done,
      S: (wasmFunction,f) => finalizeWrapper(f, function() { return wasmFunction(f,arguments.length) }),
      SB: o => o.byteOffset,
      SC: (x0,x1) => x0.warn(x1),
      SD: (jsArray, jsArrayOffset, wasmArray, wasmArrayOffset, length) => {
        const setValue = dartInstance.exports.$wasmI16ArraySet;
        for (let i = 0; i < length; i++) {
          setValue(wasmArray, wasmArrayOffset + i, jsArray[jsArrayOffset + i]);
        }
      },
      SE: (x0,x1) => x0.getModifierState(x1),
      SF: () => globalThis.console,
      SG: (x0,x1) => { x0.value = x1 },
      SH: () => Date.now(),
      SI: (o, offsetInBytes, lengthInBytes) => {
        var dst = new ArrayBuffer(lengthInBytes);
        new Uint8Array(dst).set(new Uint8Array(o, offsetInBytes, lengthInBytes));
        return new DataView(dst);
      },
      SJ: x0 => x0.close(),
      SK: x0 => x0.read(),
      T: (x0,x1) => ({initializeEngine: x0,autoStart: x1}),
      TB: o => o.buffer,
      TC: x0 => x0.console,
      TD: (jsArray, jsArrayOffset, wasmArray, wasmArrayOffset, length) => {
        const setValue = dartInstance.exports.$wasmI32ArraySet;
        for (let i = 0; i < length; i++) {
          setValue(wasmArray, wasmArrayOffset + i, jsArray[jsArrayOffset + i]);
        }
      },
      TE: x0 => x0.buttons,
      TF: s => s.trimRight(),
      TG: (x0,x1) => { x0.value = x1 },
      TH: () => 1000 * performance.now(),
      TI: (a, s, e) => a.slice(s, e),
      TJ: x0 => x0.naturalHeight,
      TK: x0 => x0.body,
      U: (wasmFunction,f) => finalizeWrapper(f, function(x0,x1) { return wasmFunction(f,arguments.length,x0,x1) }),
      UB: Function.prototype.call.bind(DataView.prototype.getUint8),
      UC: () => globalThis.window,
      UD: (s) => +s,
      UE: x0 => x0.ctrlKey,
      UF: x0 => x0.blur(),
      UG: x0 => x0.value,
      UH: x0 => new Uint8Array(x0),
      UI: (x0,x1) => x0.error(x1),
      UJ: x0 => x0.naturalWidth,
      UK: (x0,x1) => new OffscreenCanvas(x0,x1),
      V: x0 => new Promise(x0),
      VB: (b, o) => new DataView(b, o),
      VC: (o, c) => o instanceof c,
      VD: s => {
        if (!/^\s*[+-]?(?:Infinity|NaN|(?:\.\d+|\d+(?:\.\d*)?)(?:[eE][+-]?\d+)?)\s*$/.test(s)) {
          return NaN;
        }
        return parseFloat(s);
      },
      VE: x0 => x0.getBoundingClientRect(),
      VF: x0 => x0.button,
      VG: x0 => x0.selectionDirection,
      VH: (x0,x1,x2) => x0.slice(x1,x2),
      VI: () => globalThis.console,
      VJ: (x0,x1) => { x0.src = x1 },
      VK: x0 => x0.assetBase,
      W: (x0,x1,x2) => x0.call(x1,x2),
      WB: (b, o, l) => new DataView(b, o, l),
      WC: (string, token) => string.split(token),
      WD: s => s.trim(),
      WE: x0 => x0.y,
      WF: (x0,x1) => x0.prepend(x1),
      WG: x0 => x0.selectionStart,
      WH: (x0,x1) => x0.decode(x1),
      WI: () => new MessageChannel(),
      WJ: x0 => x0.displayHeight,
      WK: x0 => x0.loader,
      X: (constructor, args) => {
        const factoryFunction = constructor.bind.apply(
            constructor, [null, ...args]);
        return new factoryFunction();
      },
      XB: Function.prototype.call.bind(DataView.prototype.getFloat64),
      XC: o => o instanceof Array,
      XD: x0 => x0.classList,
      XE: x0 => x0.x,
      XF: x0 => x0.parentElement,
      XG: x0 => x0.selectionEnd,
      XH: (x0,x1) => x0.adoptText(x1),
      XI: (wasmFunction,f) => finalizeWrapper(f, function(x0) { return wasmFunction(f,arguments.length,x0) }),
      XJ: x0 => x0.displayWidth,
      XK: () => globalThis._flutter,
      Y: x0 => new Array(x0),
      YB: o => {
        if (o === null || o === undefined) return 0;
        if (o instanceof Float64Array) return 1;
        return 2;
      },
      YC: (a, i) => a[i],
      YD: x0 => x0.relatedTarget,
      YE: x0 => x0.top,
      YF: x0 => x0.innerHeight,
      YG: x0 => x0.value,
      YH: x0 => x0.first(),
      YI: x0 => x0.port2,
      YJ: x0 => x0.duration,
      Z: o => [o],
      ZB: Function.prototype.call.bind(DataView.prototype.setFloat64),
      ZC: a => a.length,
      ZD: x0 => x0.hasFocus(),
      ZE: x0 => x0.left,
      ZF: x0 => x0.innerWidth,
      ZG: x0 => x0.selectionDirection,
      ZH: x0 => x0.next(),
      ZI: (x0,x1) => { x0.onmessage = x1 },
      ZJ: (x0,x1) => ({frameIndex: x0,completeFramesOnly: x1}),
      a: (o0, o1) => [o0, o1],
      aB: (t, s) => t.set(s),
      aC: (x0,x1) => x0.test(x1),
      aD: x0 => x0.shiftKey,
      aE: x0 => x0.scrollTop,
      aF: x0 => x0.height,
      aG: x0 => x0.selectionStart,
      aH: x0 => x0.current(),
      aI: x0 => globalThis.Object.keys(x0),
      aJ: (x0,x1) => x0.decode(x1),
      b: (o0, o1, o2) => [o0, o1, o2],
      bB: Function.prototype.call.bind(DataView.prototype.setFloat32),
      bC: x0 => x0.userAgent,
      bD: x0 => x0.body,
      bE: x0 => x0.offsetTop,
      bF: x0 => x0.width,
      bG: x0 => x0.selectionEnd,
      bH: (x0,x1) => new Intl.v8BreakIterator(x0,x1),
      bI: x0 => x0.length,
      bJ: x0 => x0.image,
      c: (o0, o1, o2, o3) => [o0, o1, o2, o3],
      cB: Function.prototype.call.bind(DataView.prototype.getFloat32),
      cC: x0 => x0.navigator,
      cD: x0 => x0.visibilityState,
      cE: x0 => x0.scrollLeft,
      cF: x0 => x0.clientHeight,
      cG: (x0,x1) => { x0.name = x1 },
      cH: x0 => x0.v8BreakIterator,
      cI: (o) => Array.isArray(o) || o instanceof Array,
      cJ: x0 => x0.close(),
      d: (x0,x1,x2) => { x0[x1] = x2 },
      dB: o => {
        if (o === null || o === undefined) return 0;
        if (o instanceof Float32Array) return 1;
        return 2;
      },
      dC: Function.prototype.call.bind(String.prototype.toLowerCase),
      dD: (x0,x1,x2) => x0.removeEventListener(x1,x2),
      dE: x0 => x0.offsetLeft,
      dF: x0 => x0.clientWidth,
      dG: (x0,x1) => { x0.placeholder = x1 },
      dH: () => globalThis.Intl,
      dI: (o, t) => typeof o === t,
      dJ: (x0,x1,x2,x3,x4) => ({type: x0,data: x1,premultiplyAlpha: x2,colorSpaceConversion: x3,preferAnimation: x4}),
      e: o => o,
      eB: Function.prototype.call.bind(DataView.prototype.getUint32),
      eC: Object.is,
      eD: x0 => x0.disconnect(),
      eE: x0 => x0.offsetParent,
      eF: x0 => x0.isConnected,
      eG: (x0,x1) => { x0.autocomplete = x1 },
      eH: (x0,x1) => x0.segment(x1),
      eI: x0 => x0.data,
      eJ: x0 => new window.ImageDecoder(x0),
      f: (o, p) => o[p],
      fB: o => {
        if (o === null || o === undefined) return 0;
        if (o instanceof Uint32Array) return 1;
        return 2;
      },
      fC: x0 => x0.vendor,
      fD: x0 => new Intl.Locale(x0),
      fE: x0 => x0.offsetY,
      fF: x0 => x0.head,
      fG: (x0,x1) => { x0.type = x1 },
      fH: x0 => x0.index,
      fI: x0 => x0.port1,
      fJ: x0 => x0.name,
      g: () => globalThis,
      gB: Function.prototype.call.bind(DataView.prototype.getInt32),
      gC: (x0,x1) => x0.createTextNode(x1),
      gD: x0 => x0.region,
      gE: x0 => x0.offsetX,
      gF: (x0,x1) => { x0.content = x1 },
      gG: (x0,x1) => { x0.name = x1 },
      gH: x0 => x0.next(),
      gI: (x0,x1) => new SharedWorker(x0,x1),
      gJ: x0 => x0.repetitionCount,
      h: (wasmFunction,f) => finalizeWrapper(f, function(x0) { return wasmFunction(f,arguments.length,x0) }),
      hB: o => {
        if (o === null || o === undefined) return 0;
        if (o instanceof Int32Array) return 1;
        return 2;
      },
      hC: (x0,x1) => { x0.id = x1 },
      hD: x0 => x0.script,
      hE: (o, p, r) => o.replace(p, () => r),
      hF: (x0,x1) => { x0.name = x1 },
      hG: (x0,x1) => { x0.placeholder = x1 },
      hH: x0 => x0.value,
      hI: x0 => new Worker(x0),
      hJ: x0 => x0.frameCount,
      i: (wasmFunction,f) => finalizeWrapper(f, function(x0) { return wasmFunction(f,arguments.length,x0) }),
      iB: o => o instanceof Uint16Array,
      iC: (x0,x1) => { x0.nonce = x1 },
      iD: x0 => x0.language,
      iE: (x0,x1) => { x0.lastIndex = x1 },
      iF: (x0,x1) => x0.removeChild(x1),
      iG: (x0,x1) => { x0.scrollTop = x1 },
      iH: x0 => x0.done,
      iI: (x0,x1,x2) => x0.postMessage(x1,x2),
      iJ: x0 => x0.selectedTrack,
      j: (x0,x1) => ({addView: x0,removeView: x1}),
      jB: Function.prototype.call.bind(DataView.prototype.getUint16),
      jC: x0 => x0.nonce,
      jD: x0 => x0.languages,
      jE: (s, m) => {
        try {
          return new RegExp(s, m);
        } catch (e) {
          return String(e);
        }
      },
      jF: x0 => x0.firstChild,
      jG: (x0,x1,x2) => x0.setSelectionRange(x1,x2),
      jH: (o, m, a) => o[m].apply(o, a),
      jI: (o, p, v) => o[p] = v,
      jJ: x0 => x0.completed,
      k: (l, r) => l === r,
      kB: o => o instanceof Int16Array,
      kC: () => globalThis.window.flutterConfiguration,
      kD: (x0,x1) => x0.observe(x1),
      kE: o => o instanceof RegExp,
      kF: x0 => x0.viewConstraints,
      kG: (x0,x1,x2) => x0.setSelectionRange(x1,x2),
      kH: x0 => x0.iterator,
      kI: (x0,x1) => { x0.onerror = x1 },
      kJ: x0 => x0.ready,
      l: x0 => x0.random(),
      lB: Function.prototype.call.bind(DataView.prototype.getInt16),
      lC: (x0,x1) => x0.attachShadow(x1),
      lD: (wasmFunction,f) => finalizeWrapper(f, function(x0,x1) { return wasmFunction(f,arguments.length,x0,x1) }),
      lE: x0 => x0.dotAll,
      lF: x0 => x0.hostElement,
      lG: s => {
        if (/[[\]{}()*+?.\\^$|]/.test(s)) {
            s = s.replace(/[[\]{}()*+?.\\^$|]/g, '\\$&');
        }
        return s;
      },
      lH: () => globalThis.Symbol,
      lI: (wasmFunction,f) => finalizeWrapper(f, function(x0) { return wasmFunction(f,arguments.length,x0) }),
      lJ: x0 => x0.tracks,
      m: o => o,
      mB: o => o instanceof Uint8ClampedArray,
      mC: (x0,x1) => x0.createElement(x1),
      mD: x0 => new ResizeObserver(x0),
      mE: x0 => x0.unicode,
      mF: (wasmFunction,f) => finalizeWrapper(f, function(x0) { return wasmFunction(f,arguments.length,x0) }),
      mG: x0 => x0.keyCode,
      mH: (x0,x1) => new Intl.Segmenter(x0,x1),
      mI: (x0,x1,x2) => x0.postMessage(x1,x2),
      mJ: () => globalThis.window.ImageDecoder,
      n: o => {
        if (o === undefined || o === null) return 0;
        if (typeof o === 'number') return 1;
        return 2;
      },
      nB: o => {
        if (o === null || o === undefined) return 0;
        if (o instanceof Uint8Array) return 1;
        return 2;
      },
      nC: x0 => x0.scale,
      nD: (x0,x1) => x0.getPropertyValue(x1),
      nE: x0 => x0.ignoreCase,
      nF: x0 => ({runApp: x0}),
      nG: (x0,x1) => x0.scrollIntoView(x1),
      nH: x0 => x0.Segmenter,
      nI: x0 => x0.port,
      nJ: () => globalThis.document.baseURI,
      o: () => globalThis.Math,
      oB: Function.prototype.call.bind(DataView.prototype.setInt32),
      oC: x0 => x0.visualViewport,
      oD: x0 => globalThis.parseFloat(x0),
      oE: x0 => x0.multiline,
      oF: Function.prototype.call.bind(DataView.prototype.getBigInt64),
      oG: x0 => x0.multiViewEnabled,
      oH: x0 => x0.buffer,
      oI: (x0,x1) => { x0.onerror = x1 },
      oJ: (x0,x1,x2,x3,x4,x5,x6,x7,x8,x9) => x0.drawImage(x1,x2,x3,x4,x5,x6,x7,x8,x9),
      p: (x0,x1,x2,x3) => x0.addEventListener(x1,x2,x3),
      pB: Function.prototype.call.bind(DataView.prototype.setUint32),
      pC: x0 => x0.devicePixelRatio,
      pD: (x0,x1) => x0.getComputedStyle(x1),
      pE: (o, p, r) => o.replaceAll(p, () => r),
      pF: Function.prototype.call.bind(DataView.prototype.setBigInt64),
      pG: (x0,x1) => x0.replaceWith(x1),
      pH: x0 => x0.wasmMemory,
      pI: (wasmFunction,f) => finalizeWrapper(f, function(x0) { return wasmFunction(f,arguments.length,x0) }),
      pJ: (x0,x1) => x0.getContext(x1),
      q: b => !!b,
      qB: Function.prototype.call.bind(DataView.prototype.setInt16),
      qC: x0 => x0.height,
      qD: x0 => x0.documentElement,
      qE: x0 => x0.deltaMode,
      qF: (o, start, length) => new BigInt64Array(o.buffer, o.byteOffset + start, length),
      qG: (x0,x1) => { x0.className = x1 },
      qH: () => globalThis.window._flutter_skwasmInstance,
      qI: () => {
        return typeof process != "undefined" &&
               Object.prototype.toString.call(process) == "[object process]" &&
               process.platform == "win32"
      },
      qJ: (x0,x1) => { x0.height = x1 },
      r: () => globalThis.document,
      rB: Function.prototype.call.bind(DataView.prototype.setUint16),
      rC: x0 => x0.width,
      rD: x0 => x0.computedStyleMap(),
      rE: x0 => x0.deltaY,
      rF: o => o.byteLength,
      rG: (x0,x1) => { x0.tabIndex = x1 },
      rH: () => new TextDecoder(),
      rI: () => {
        // On browsers return `globalThis.location.href`
        if (globalThis.location != null) {
          return globalThis.location.href;
        }
        return null;
      },
      rJ: (x0,x1) => { x0.width = x1 },
      s: (wasmFunction,f) => finalizeWrapper(f, function(x0) { return wasmFunction(f,arguments.length,x0) }),
      sB: Function.prototype.call.bind(DataView.prototype.setUint8),
      sC: x0 => x0.screen,
      sD: (x0,x1) => x0.get(x1),
      sE: x0 => x0.deltaX,
      sF: (x0,x1,x2,x3) => x0.pushState(x1,x2,x3),
      sG: (x0,x1) => { x0.action = x1 },
      sH: (map, o, v) => map.set(o, v),
      sI: x0 => globalThis.location.replace(x0),
      sJ: (x0,x1) => x0.transferFromImageBitmap(x1),
      t: (x0,x1) => x0.focus(x1),
      tB: Function.prototype.call.bind(DataView.prototype.setInt8),
      tC: (string, times) => string.repeat(times),
      tD: (o, p) => p in o,
      tE: x0 => x0.wheelDeltaY,
      tF: x0 => x0.history,
      tG: (x0,x1) => { x0.method = x1 },
      tH: (map, o) => map.get(o),
      tI: x0 => x0.pop(),
      tJ: x0 => x0.rasterEndMilliseconds,
      u: () => ({}),
      uB: Function.prototype.call.bind(DataView.prototype.getInt8),
      uC: o => {
        if (o === null || o === undefined) return 0;
        if (typeof(o) === 'string') return 1;
        return 2;
      },
      uD: (x0,x1) => { x0.textContent = x1 },
      uE: x0 => x0.wheelDeltaX,
      uF: x0 => x0.search,
      uG: (x0,x1) => { x0.noValidate = x1 },
      uH: () => new WeakMap(),
      uI: () => new AbortController(),
      uJ: x0 => x0.rasterStartMilliseconds,
      v: (o, p, v) => o[p] = v,
      vB: o => {
        if (o === null || o === undefined) return 0;
        if (o instanceof Int8Array) return 1;
        return 2;
      },
      vC: x0 => x0.tabIndex,
      vD: (wasmFunction,f) => finalizeWrapper(f, function(x0) { return wasmFunction(f,arguments.length,x0) }),
      vE: x0 => x0.bottom,
      vF: x0 => x0.location,
      vG: x0 => x0.click(),
      vH: x0 => x0.debugSkipFontRetryDelay,
      vI: (x0,x1,x2,x3,x4,x5) => ({method: x0,headers: x1,body: x2,credentials: x3,redirect: x4,signal: x5}),
      vJ: x0 => x0.imageBitmaps,
      w: () => [],
      wB: (o, start, length) => new Float64Array(o.buffer, o.byteOffset + start, length),
      wC: (x0,x1) => x0.contains(x1),
      wD: x0 => x0.matches,
      wE: x0 => x0.right,
      wF: x0 => x0.pathname,
      wG: (x0,x1) => x0.getElementsByClassName(x1),
      wH: (x0,x1,x2) => x0.set(x1,x2),
      wI: (x0,x1) => globalThis.fetch(x0,x1),
      wJ: x0 => x0.canvasKitMaximumSurfaces,
      x: (a, i) => a.push(i),
      xB: (o, start, length) => new Float32Array(o.buffer, o.byteOffset + start, length),
      xC: x0 => x0.activeElement,
      xD: (x0,x1) => x0.matchMedia(x1),
      xE: x0 => x0.clientY,
      xF: (x0,x1,x2,x3) => x0.replaceState(x1,x2,x3),
      xG: (jsArray, jsArrayOffset, wasmArray, wasmArrayOffset, length) => {
        const setValue = dartInstance.exports.$wasmF32ArraySet;
        for (let i = 0; i < length; i++) {
          setValue(wasmArray, wasmArrayOffset + i, jsArray[jsArrayOffset + i]);
        }
      },
      xH: x0 => x0.fontFallbackBaseUrl,
      xI: (x0,x1) => x0.get(x1),
      xJ: x0 => x0.hostElement,
      y: x0 => new Int8Array(x0),
      yB: (o, start, length) => new Uint32Array(o.buffer, o.byteOffset + start, length),
      yC: x0 => x0.parentNode,
      yD: x0 => x0.matches,
      yE: x0 => x0.clientX,
      yF: o => {
        const proto = Object.getPrototypeOf(o);
        return proto === Object.prototype || proto === null;
      },
      yG: (jsArray, jsArrayOffset, wasmArray, wasmArrayOffset, length) => {
        const setValue = dartInstance.exports.$wasmF64ArraySet;
        for (let i = 0; i < length; i++) {
          setValue(wasmArray, wasmArrayOffset + i, jsArray[jsArrayOffset + i]);
        }
      },
      yH: (handle) => clearInterval(handle),
      yI: (wasmFunction,f) => finalizeWrapper(f, function(x0,x1,x2) { return wasmFunction(f,arguments.length,x0,x1,x2) }),
      yJ: x0 => x0.location,
      z: (jsArray, jsArrayOffset, wasmArray, wasmArrayOffset, length) => {
        const getValue = dartInstance.exports.$wasmI8ArrayGet;
        for (let i = 0; i < length; i++) {
          jsArray[jsArrayOffset + i] = getValue(wasmArray, wasmArrayOffset + i);
        }
      },
      zB: (o, start, length) => new Int32Array(o.buffer, o.byteOffset + start, length),
      zC: x0 => x0.tagName,
      zD: o => typeof o === 'function' && o[jsWrappedDartFunctionSymbol] === true,
      zE: x0 => x0.changedTouches,
      zF: o => Object.keys(o),
      zG: (x0,x1) => x0.dispatchEvent(x1),
      zH: (ms, c) =>
      setInterval(() => dartInstance.exports.$invokeCallback(c), ms),
      zI: (x0,x1) => x0.forEach(x1),
      zJ: (x0,x1) => x0.getModifierState(x1),

    };

    const baseImports = {
      _: dart2wasm,
      Math: Math,
      Date: Date,
      Object: Object,
      Array: Array,
      Reflect: Reflect,
      WebAssembly: {
        JSTag: WebAssembly.JSTag,
      },
      "": new Proxy({}, { get(_, prop) { return prop; } }),

    };

    

    dartInstance = await WebAssembly.instantiate(this.module, {
      ...baseImports,
      ...additionalImports,
      
    });

    return new InstantiatedApp(this, dartInstance);
  }
}

class InstantiatedApp {
  constructor(compiledApp, instantiatedModule) {
    this.compiledApp = compiledApp;
    this.instantiatedModule = instantiatedModule;
  }

  // Call the main function with the given arguments.
  invokeMain(...args) {
    this.instantiatedModule.exports.$invokeMain(args);
  }
}
