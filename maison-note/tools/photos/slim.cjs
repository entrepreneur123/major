// The same picture in the size it is shown in: many of the brands' image servers make it, when asked in their own way.
// An address given in full size (up to 1 MB) becomes one with {w} for the width, or the server's own middle size.
const DW = { 'www.marni.com': 'AAPK_PRD', 'www.maisonmargiela.com': 'AAPK_PRD', 'www.jilsander.com': 'BGNJ_PRD', 'www.versace.com': 'BGWN_PRD', 'www.dolcegabbana.com': 'BKDB_PRD', 'www.lanvin.com': 'BGDG_PRD' };
const RULES = [
  [/^(https:\/\/objects-prod\.cdn\.chopard\.com)\/\/(ProductsAssets\/Web\/[^?&"]+\.png)$/, '$1/q_auto,f_auto,dpr_auto/e_trim/w_iw,h_ih,c_lpad,g_center/c_pad,ar_1:1,w_{w},e_sharpen:60/$2'],
  [/^(https:\/\/media\.tiffany\.com\/is\/image\/tco\/[^?]+)$/, '$1?wid={w}&fmt=webp&qlt=85'],
  [/^(https:\/\/www\.(?:prada|miumiu)\.com\/content\/dam\/(?:prada|miumiu)bkg_products\/[^?]+\/cq5dam\.web\.[a-z]+)\.\d+\.\d+\.jpg,?$/, '$1.{w}.{w}.jpg'],
  [/^(https:\/\/www\.(?:prada|miumiu)\.com\/content\/dam\/(?:prada|miumiu)bkg_products\/(?!.*_jcr_content)[^?]+\.jpg)$/, '$1/_jcr_content/renditions/cq5dam.web.hebebed.{w}.{w}.jpg'],
  [/^(https:\/\/www\.church-footwear\.com\/content\/dam\/[^?]+\.jpg\/_jcr_content\/renditions\/cq5dam\.web)\.\d+\.\d+\.jpg$/, '$1.{w}.{w}.jpg'],
  [/^(https:\/\/media\.assets\.burberry\.com\/image\/upload\/)([0-9A-F-]{30,}(?:\?.*)?)$/, '$1f_auto,q_auto,w_{w}/$2'],
  [/^(https:\/\/www\.buccellati\.com\/media\/catalog\/product\/[^?]+)(?:\?.*)?$/, '$1?optimize=high&fit=bounds&height={w}&width={w}&canvas={w}:{w}'],
  [/^(https:\/\/mcprod\.courreges\.com\/media\/catalog\/product\/[^?]+)(?:\?.*)?$/, '$1?quality=85&format=auto&width={w}'],
  [/^(https:\/\/images\.armani\.com\/image\/upload\/(?:[a-z_,]*,)?w_)\d+/, '$1{w}'],
  [/^(https:\/\/us\.jimmychoo\.com\/dw\/image\/[^?"]+\.jpg)[?",]?.*$/, '$1?sw={w}'],
  [/^(https:\/\/www\.graff\.com\/[^?]+)\?sw=\d+&sh=\d+$/, '$1?sw={w}&sh={w}'],
  [/^(https:\/\/www\.gianvitorossi\.com\/dw\/image\/[^?]+)\?sw=\d+&q=85$/, '$1?sw={w}&q=85'],
  [/^(https:\/\/www\.renecaovilla\.com\/dw\/image\/[^?]+)\?sw=\d+&sh=\d+&sm=fit$/, '$1?sw={w}&sm=fit'],
  [/^https:\/\/(?:admin|media)\.aquazzura\.com\/([^?]+)(?:\?.*)?$/, 'https://media.aquazzura.com/$1?auto=compress&w={w}'],
  [/^(https:\/\/www\.omegawatches\.co\.kr\/media\/catalog\/product\/[^?]+)(?:\?.*)?$/, '$1?w={w}'],
  [/^(https:\/\/productimage\.zegna\.com\/is\/image\/[^?]+)\?wid=\d+&hei=\d+$/, '$1?wid={w}'],
  [/^(https:\/\/images\.missonistore\.com\/seecommerce\/mainimage_l)_2x\//, '$1/'],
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
