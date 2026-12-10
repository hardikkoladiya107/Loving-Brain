module.exports = {
  env: {
    es2022: true,
    node: true,
  },
  parserOptions: {
    ecmaVersion: 2022,
  },
  extends: [
    "eslint:recommended",
    "google",
  ],
  rules: {
    "no-restricted-globals": ["error", "name", "length"],
    "prefer-arrow-callback": "error",
    "quotes": ["error", "double", {"allowTemplateLiterals": true}],
    "max-len": ["error", {
      "code": 100,
      "ignoreUrls": true,
      "ignoreStrings": true,
      "ignoreTemplateLiterals": true,
      "ignoreComments": true,
    }],
  },
  overrides: [
    {
      files: ["**/*.spec.*", "tests/**/*.js"],
      env: {
        mocha: true,
        jest: true,
      },
      rules: {
        "require-jsdoc": "off",
        "valid-jsdoc": "off",
      },
    },
  ],
  globals: {},
};
