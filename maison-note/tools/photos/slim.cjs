// The same picture in the size it is shown in: many of the brands' image servers make it, when asked in their own way.
// An address given in full size (up to 1 MB) becomes one with {w} for the width, or the server's own middle size.
const DW = { 'www.marni.com': 'AAPK_PRD', 'www.maisonmargiela.com': 'AAPK_PRD', 'www.jilsander.com': 'BGNJ_PRD', 'www.versace.com': 'BGWN_PRD', 'www.dolcegabbana.com': 'BKDB_PRD' };
const RULES = [
  [/^(https:\/\/www\.chanel\.com\/images\/[^,]*\/)f_auto((?:,t_\w+)?)\/\//, '$1f_auto$2,q_auto,w_{w}//'],
  [/^(https:\/\/(?:cdn\.media\.amplience\.net|media\.debeers\.com)\/i\/[^?]+)$/, '$1?w={w}&fmt=webp&qlt=80'],
  [/^(https:\/\/images\.ctfassets\.net\/[^?]+)$/, '$1?w={w}&fm=webp&q=80'],
  [/^(https:\/\/www\.vancleefarpels\.com\/content\/dam\/rcq\/[^?]+\.(png|jpe?g))$/, '$1.transform.vca-w{w}-1x.$2'],
  [/^(https:\/\/www\.panerai\.com\/content\/dam\/rcq\/[^?]+\.(png|jpe?g))$/, '$1.transform.global_image_375_2x.$2'],
  [/^(https:\/\/[a-z-]+\.dam\.kering\.com\/asset\/[^/]+\/)(?:eCom|Original-Ecom|Large)\//, '$1Medium/'],
  [/^(https:\/\/media\.(?:rolex|tudorwatch)\.com\/.*\/c_limit,w_)\d+\//, '$1{w}/'],
  [/^(https:\/\/www\.cartier\.com\/dw\/image\/[^?]+)\?sw=\d+&sh=\d+&sm=fit&sfrm=png$/, '$1?sw={w}&sh={w}&sm=fit&sfrm=png'],
  [/^(https:\/\/assets\.givenchy\.com\/[^?]+)\?imwidth=\d+$/, '$1?imwidth={w}'],
  [/^(https:\/\/canalius\.vtexassets\.com\/arquivos\/ids\/\d+)\//, '$1-{w}-auto/'],
  [/^(https:\/\/media\.jimmychoo\.com\/image\/upload\/)q_auto:best,f_auto,dpr_2\.0(?:,w_\d+,h_\d+,c_fit)?\//, '$1q_auto,f_auto,w_{w},c_limit/'],
  [/^(https:\/\/objects-prod\.cdn\.chopard\.com\/.*,w_)\d+(,e_sharpen)/, '$1{w}$2'],
];
function slim(u) {
  if (u.includes('{w}')) return u;
  const m = /^https:\/\/([^/]+)\/on\/demandware\.static\//.exec(u);
  if (m && DW[m[1]]) return `${u.replace('/on/demandware.static/', `/dw/image/v2/${DW[m[1]]}/on/demandware.static/`).replace(/\?.*$/, '')}?sw={w}`;
  for (const [r, to] of RULES) if (r.test(u)) return u.replace(r, to);
  return u;
}
module.exports = { slim };
