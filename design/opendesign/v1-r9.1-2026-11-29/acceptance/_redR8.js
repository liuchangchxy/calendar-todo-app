// RED evidence — the SAME cases as runR8.js, printed as observations, no assertions.
// Run against the frozen baseline tree:
//   BASE_DIR=<tree>/design/opendesign/v1-r9.1-2026-11-29 node cdp.js _redR8.js
// (cdp.js always resolves the script and index.html relative to its own directory,
//  so this file must be copied next to cdp.js in the baseline tree first.)
module.exports = async (b) => require('./runR8.js').run(b, 'RED');
