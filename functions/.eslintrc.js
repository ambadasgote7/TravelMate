module.exports = {
  root: true,
  env: {
    es6: true,
    node: true,
  },
  extends: [
    "eslint:recommended",
    "google",
  ],
  parserOptions: {
    ecmaVersion: 2020,  // Changed from 2018 to 2020 to support optional chaining
    sourceType: "module",
  },
  rules: {
    "quotes": ["error", "double"],
    "object-curly-spacing": ["error", "never"],
    "max-len": ["error", {"code": 130}],  // Increased line length limit
    "indent": "off",  // Disabled indentation checks
    "comma-dangle": "off",  // Disabled trailing comma checks
    "no-multi-spaces": "off"  // Disabled multiple spaces check
  },
};
