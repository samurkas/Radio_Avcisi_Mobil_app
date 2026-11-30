"use strict";
const { initializeApp } = require("firebase-admin/app");
const { getFirestore } = require("firebase-admin/firestore");
const { onCall, HttpsError } = require("firebase-functions/v2/https");
const { makeLeague } = require("./league");
initializeApp();
const league = makeLeague(getFirestore());
const options = {
  region: "europe-west1",
  maxInstances: 15,
  timeoutSeconds: 30,
};
function authenticated(handler) {
  return onCall(options, (request) => {
    if (
      !request.auth ||
      request.auth.token.firebase?.sign_in_provider !== "google.com"
    ) {
      throw new HttpsError("unauthenticated", "Google hesabınla giriş yap.");
    }
    return handler(request.auth.uid, request.data || {});
  });
}
exports.radioDaily = authenticated(league.daily);
exports.radioBoard = authenticated(league.board);

exports.radioProfile = authenticated(league.profile);
