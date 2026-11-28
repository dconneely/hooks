// commitlint's Conventional Commits rules, unchanged, for the lint-commit-msg
// hook. lib/run-tool.js passes this file with --config, so a consumer's own
// commitlint config is not read (verified with 21.2.4).
//
// `extends` rather than an `import`: commitlint resolves it both beside this
// file, where a consumer's install puts the package, and through NODE_PATH,
// where this repository's local copy has it. An ESM import ignores NODE_PATH
// (verified with Node.js 26 on Windows).
export default { extends: ['@commitlint/config-conventional'] };
