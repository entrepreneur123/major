// The brands' preview pictures come from their own sites. Tests must not depend on those (or call them hundreds of
// times), so every outside request is answered here with a one-pixel picture.
const PX = Buffer.from('iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg==', 'base64');
exports.still = async (ctx) => { await ctx.route(/^https:\/\//, (r) => r.fulfill({ contentType: 'image/png', body: PX })); return ctx; };
