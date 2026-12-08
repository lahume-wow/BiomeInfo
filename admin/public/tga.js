export function decodeTga(buffer) {
  const b = new Uint8Array(buffer);
  const idLength = b[0];
  const type = b[2];
  const width = b[12] | (b[13] << 8);
  const height = b[14] | (b[15] << 8);
  const depth = b[16];
  const topDown = (b[17] & 0x20) !== 0;
  if ((type !== 2 && type !== 10) || (depth !== 24 && depth !== 32)) throw new Error('Unsupported TGA');
  const bytes = depth / 8;
  const pixels = new Uint8ClampedArray(width * height * 4);
  let src = 18 + idLength + (b[1] ? (b[5] | (b[6] << 8)) * Math.ceil(b[7] / 8) : 0);
  const put = (index, offset) => {
    const row = Math.floor(index / width);
    const col = index % width;
    const y = topDown ? row : height - 1 - row;
    const dst = (y * width + col) * 4;
    pixels[dst] = b[offset + 2];
    pixels[dst + 1] = b[offset + 1];
    pixels[dst + 2] = b[offset];
    pixels[dst + 3] = bytes === 4 ? b[offset + 3] : 255;
  };
  let index = 0;
  const total = width * height;
  if (type === 2) {
    for (; index < total; index++, src += bytes) put(index, src);
  } else {
    while (index < total) {
      const header = b[src++];
      const count = (header & 0x7f) + 1;
      if (header & 0x80) {
        for (let i = 0; i < count; i++) put(index++, src);
        src += bytes;
      } else {
        for (let i = 0; i < count; i++, src += bytes) put(index++, src);
      }
    }
  }
  return { width, height, pixels };
}

export function encodeTga(canvas) {
  const { width, height } = canvas;
  const data = canvas.getContext('2d').getImageData(0, 0, width, height).data;
  const out = new Uint8Array(18 + width * height * 4);
  out[2] = 2;
  out[12] = width & 255;
  out[13] = width >> 8;
  out[14] = height & 255;
  out[15] = height >> 8;
  out[16] = 32;
  out[17] = 8;
  let o = 18;
  for (let y = height - 1; y >= 0; y--) {
    for (let x = 0; x < width; x++) {
      const i = (y * width + x) * 4;
      out[o++] = data[i + 2];
      out[o++] = data[i + 1];
      out[o++] = data[i];
      out[o++] = data[i + 3];
    }
  }
  return out;
}

export function toBase64(bytes) {
  let s = '';
  for (let i = 0; i < bytes.length; i += 0x8000) s += String.fromCharCode.apply(null, bytes.subarray(i, i + 0x8000));
  return btoa(s);
}

export function svgImage(svg) {
  return new Promise((resolve, reject) => {
    const img = new Image();
    img.onload = () => resolve(img);
    img.onerror = () => reject(new Error('This SVG cannot be drawn.'));
    img.src = 'data:image/svg+xml;charset=utf-8,' + encodeURIComponent(svg);
  });
}

export async function renderSvg(svg, width, height) {
  const img = await svgImage(svg);
  const canvas = document.createElement('canvas');
  canvas.width = width;
  canvas.height = height;
  const ctx = canvas.getContext('2d');
  ctx.imageSmoothingQuality = 'high';
  ctx.drawImage(img, 0, 0, width, height);
  return canvas;
}

export function tgaToDataUrl(buffer) {
  const { width, height, pixels } = decodeTga(buffer);
  const canvas = document.createElement('canvas');
  canvas.width = width;
  canvas.height = height;
  canvas.getContext('2d').putImageData(new ImageData(pixels, width, height), 0, 0);
  return canvas.toDataURL('image/png');
}
