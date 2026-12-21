// Local engagement signal for the weekly index. Prototype only: it reflects reactions on this device
// (wish list, reviews written here). A launched app would aggregate community signals on a server.
import { isWished, myComments } from './store.js';

export const engage = (id) => (isWished(id) ? 2 : 0) + Math.min(myComments(id).length, 3) * 1.5;
