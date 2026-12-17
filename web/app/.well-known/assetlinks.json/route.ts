// Android App Links (plan Task 6.4): Android opens /u/<code> links in the ProCap app only when this file names the app
// and the fingerprint of the key it was signed with. Fingerprints come from ANDROID_APP_SHA256 (comma-separated, from
// Play Console > App integrity, plus a debug build's for testing), so a new signing key needs no code change.
const sha256Fingerprint = /^([0-9A-F]{2}:){31}[0-9A-F]{2}$/;

export function GET() {
  const fingerprints = (process.env.ANDROID_APP_SHA256 ?? "")
    .split(",")
    .map((fingerprint) => fingerprint.trim().toUpperCase())
    .filter((fingerprint) => sha256Fingerprint.test(fingerprint));
  const statements =
    fingerprints.length === 0
      ? []
      : [
          {
            relation: ["delegate_permission/common.handle_all_urls"],
            target: { namespace: "android_app", package_name: "in.brickbytes.procap", sha256_cert_fingerprints: fingerprints },
          },
        ];
  return Response.json(statements, { headers: { "Cache-Control": "public, max-age=3600" } });
}
