# GitHub Pages Deployment

The static prototype is published from the `web/` directory by `.github/workflows/pages.yml`.

1. Open repository **Settings → Pages**.
2. Under **Build and deployment → Source**, choose **GitHub Actions**.
3. Push a change under `web/` or manually run the workflow from the Actions tab.
4. GitHub Actions will publish the site and show its URL in the deployment job.

The current site is a client-side template prototype. Do not put AI provider keys in browser JavaScript. A future AI integration must call a server-side endpoint that keeps secrets out of the client.
