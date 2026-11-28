#!/usr/bin/env node
// The lint-commit-msg hook: commitlint with config/commitlint.config.mjs
require('../lib/run-tool.js')('commitlint', process.argv.slice(2));
