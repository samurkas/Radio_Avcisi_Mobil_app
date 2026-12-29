import privacy from './privacy.html';
import terms from './terms.html';
import deleteAccount from './delete-account.html';
import { createWorker } from './router.mjs';

export default createWorker({
  privacyHtml: privacy,
  termsHtml: terms,
  deleteAccountHtml: deleteAccount,
});
