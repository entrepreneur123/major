import { topbar, empty } from '../comp.js';

export default function notFound() {
  return {
    html: `${topbar({ back: true, title: '' })}${empty('찾는 화면이 없어요.<br>주소가 바뀌었거나 삭제된 아이템일 수 있어요.', { action: '<a class="btn sm" href="#/">홈으로</a>' })}`,
    title: '찾을 수 없음',
  };
}
