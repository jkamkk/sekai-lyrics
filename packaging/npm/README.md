# Publishing sekai-lyrics to npm

The npm package is only an installer: `package.json` + `bin/sekai-lyrics.js`
+ `install.sh`. Running `npx sekai-lyrics` executes the bundled
`install.sh`, which checks the environment and clones this repository into
`~/.config/quickshell/lyrics-standalone`.

## Publish

1. Register an account at https://www.npmjs.com/signup (if needed).
2. Log in:

   ```sh
   npm login
   ```

3. From the repository root, publish:

   ```sh
   npm publish
   ```

   `sekai-lyrics` is not a scoped package, so it is public by default;
   `--access public` is not needed.

4. Bump `version` in `package.json` for every later release, then
   `npm publish` again. npm never allows re-publishing the same version.

Note: the installer clones the GitHub repository, so the repository must
be public before `npx sekai-lyrics` works for other people.
