{{flutter_js}}
{{flutter_build_config}}

// Draw the app inside #app, which fills the window (see index.html).
_flutter.loader.load({
  onEntrypointLoaded: async function (engineInitializer) {
    const appRunner = await engineInitializer.initializeEngine({ hostElement: document.getElementById('app') });
    await appRunner.runApp();
  },
});
