const fs = require('fs');
const path = require('path');
const directory = path.join(GetResourcePath(GetCurrentResourceName()), 'gallery');
const valid = id => typeof id === 'string' && /^photo_[0-9]+_[0-9]+$/.test(id);
global.exports('SaveGalleryImage', (id, data) => {
  if (!valid(id) || typeof data !== 'string' || data.length > 2800000 || !/^data:image\/(jpeg|jpg);base64,/.test(data)) return false;
  const image = Buffer.from(data.split(',')[1], 'base64');
  if (image.length < 4 || image[0] !== 255 || image[1] !== 216 || image[image.length-2] !== 255 || image[image.length-1] !== 217) return false;
  try { fs.mkdirSync(directory, {recursive: true}); fs.writeFileSync(path.join(directory, id + '.jpg'), image, {flag: 'wx'}); return true; }
  catch (error) { console.error('[forge-realtor:gallery] ' + error.message); return false; }
});
global.exports('ReadGalleryImage', id => {
  if (!valid(id)) return null;
  try { const data = fs.readFileSync(path.join(directory, id + '.jpg')); return 'data:image/jpeg;base64,' + data.toString('base64'); }
  catch (_) { return null; }
});
