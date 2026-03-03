'use strict';
const MANIFEST = 'flutter-app-manifest';
const TEMP = 'flutter-temp-cache';
const CACHE_NAME = 'flutter-app-cache';

const RESOURCES = {"flutter_bootstrap.js": "9501a2b97cea7ec7ec61c77795b9a1a8",
"version.json": "c9bd5460004590f39b970e8515f0b8aa",
"index.html": "e1f9e4c77c8fe8a62d3acb68eae54e4c",
"/": "e1f9e4c77c8fe8a62d3acb68eae54e4c",
"main.dart.js": "a021f58ba279450895d0f6c26661cc0a",
"flutter.js": "4b2350e14c6650ba82871f60906437ea",
"favicon.png": "5dcef449791fa27946b3d35ad8803796",
"icons/Icon-192.png": "ac9a721a12bbc803b44f645561ecb1e1",
"icons/Icon-maskable-192.png": "c457ef57daa1d16f64b27b786ec2ea3c",
"icons/Icon-maskable-512.png": "301a7604d45b3e739efc881eb04896ea",
"icons/Icon-512.png": "96e752610906ba2a93c65f8abe1645f1",
"manifest.json": "d0fbe8a30ee15b3b1f3b55394dad5d8e",
"assets/AssetManifest.json": "cdb89ef8593ac5e46d2b26f420f6b05d",
"assets/NOTICES": "b01f82a945907dd5d5c24a9dd1e83401",
"assets/FontManifest.json": "dc3d03800ccca4601324923c0b1d6d57",
"assets/AssetManifest.bin.json": "818b5e443c7848a4cd990cf0ee30ecaa",
"assets/packages/cupertino_icons/assets/CupertinoIcons.ttf": "89ed8f4e49bcdfc0b5bfc9b24591e347",
"assets/packages/flutter_inappwebview_web/assets/web/web_support.js": "509ae636cfdd93e49b5a6eaf0f06d79f",
"assets/packages/flutter_inappwebview/assets/t_rex_runner/t-rex.css": "5a8d0222407e388155d7d1395a75d5b9",
"assets/packages/flutter_inappwebview/assets/t_rex_runner/t-rex.html": "16911fcc170c8af1c5457940bd0bf055",
"assets/shaders/ink_sparkle.frag": "ecc85a2e95f5e9f53123dcaf8cb9b6ce",
"assets/AssetManifest.bin": "857ff247732859323b446cf26020d50f",
"assets/fonts/MaterialIcons-Regular.otf": "f1f74d33e2f6c2657ea850233907307d",
"assets/assets/icon.png": "1355ecfab928f444261385387311f0e1",
"assets/assets/libros/exodo.txt": "5c75ec4626efc667a29f29354a2f5e54",
"assets/assets/libros/amos.txt": "89179063314b0aa1fb8d3bd4e8a2a243",
"assets/assets/libros/eclesiastes.txt": "9b7d85b6c9a2c4eb2b0a649568d7b3c4",
"assets/assets/libros/lucas.txt": "785ea94a80bb5ae28dfb38d0a24ab399",
"assets/assets/libros/2_juan.txt": "b2680ce439371ccc1c04691ad8b7522f",
"assets/assets/libros/3_juan.txt": "1adada054a703989ab11350ed3ffc774",
"assets/assets/libros/cantares.txt": "1144392818152bdf74593aae9ebea32b",
"assets/assets/libros/nahum.txt": "a43592b3b4639355030daa13761e7659",
"assets/assets/libros/2_pedro.txt": "f91084a77ee516c422833f2cd5bf7af2",
"assets/assets/libros/oseas.txt": "a31e6a5061a51f6b0740869b1bde129e",
"assets/assets/libros/ezequiel.txt": "ff654cf4d35e2331d1a097f66209e9b2",
"assets/assets/libros/ester.txt": "e4b0ac0a0dc085046b0b9cf9d2ce6b82",
"assets/assets/libros/abdias.txt": "8ed4345ce34c6ee6684ff1d259e53476",
"assets/assets/libros/josue.txt": "54d03578c205d658c4c32609f51dd10c",
"assets/assets/libros/esdras.txt": "ac9a5a739ded7bbe30969ef9dcdfeab2",
"assets/assets/libros/rut.txt": "a85d6c08ac77cd4bf4ccd81b4d000bde",
"assets/assets/libros/marcos.txt": "069972f9f7ad2b55314e35bf6343e983",
"assets/assets/libros/jonas.txt": "8392dce6780fc7dfd1e2c5a9bd2637fe",
"assets/assets/libros/filemon.txt": "47f08e82441210d534bcceba101e4be5",
"assets/assets/libros/sofonias.txt": "e32af3b04f8831bfcb1edd8b1b38ed6e",
"assets/assets/libros/2_reyes.txt": "e0c8f87fc2d3d4732ebf2044bf2a100b",
"assets/assets/libros/santiago.txt": "1596337adcb40ba86e96ad8d7cec303f",
"assets/assets/libros/joel.txt": "6e8e54aae279640f8cee93cc5bdaa7c2",
"assets/assets/libros/habacuc.txt": "afec4f22a875c0d2cd72a51e0a45e644",
"assets/assets/libros/zacarias.txt": "446e2e9cce6ae38b4dd56c407e62ebd1",
"assets/assets/libros/proverbios.txt": "b7cfd25ed949dd2b759b0607d45fafbb",
"assets/assets/libros/hechos.txt": "3ba65747a5bff175a62d9c2f611d3225",
"assets/assets/libros/1_samuel.txt": "8b6339612a069f64bed698cc5519a8e8",
"assets/assets/libros/1_cronicas.txt": "93c90993152df035523d5f7c8df5514d",
"assets/assets/libros/deuteronomio.txt": "7aa7af93f6faf9c4e1a4b60b610e4707",
"assets/assets/libros/genesis.txt": "97c366a73ecae8e022da8c56727699bd",
"assets/assets/libros/jueces.txt": "fbc77f3e823566fb85cfe38c819feff1",
"assets/assets/libros/juan.txt": "c60d2b8e6f2924ad7e613a42e86d78e9",
"assets/assets/libros/1_reyes.txt": "5a41ba034471ce978f2e684969baf2ef",
"assets/assets/libros/2_samuel.txt": "063639d1551df1f88fc615a939e2b77b",
"assets/assets/libros/nehemias.txt": "8a205c7187a14dea68a3c8b688e7b576",
"assets/assets/libros/miqueas.txt": "afd04d735c4c6ee0ce8f73311bf0a435",
"assets/assets/libros/colosenses.txt": "f28532d3b0d2e71cf412e2f4302fc4b2",
"assets/assets/libros/mateo.txt": "5d037f4e6becaec5c0b9284f8de706a2",
"assets/assets/libros/levitico.txt": "24051fa5a81985a8b909dea2ce0dc4b0",
"assets/assets/libros/job.txt": "0ab1a2677fda149e2d234337875c1e23",
"assets/assets/libros/malaquias.txt": "2c048616cd3ced831082ac65e31575ba",
"assets/assets/libros/numeros.txt": "326d6ef04a6db06b3aa677408a33c4d5",
"assets/assets/libros/2_corintios.txt": "576fd1aaea50597d6a93ea111a398404",
"assets/assets/libros/tito.txt": "74807e863db9f60801046447c3251d72",
"assets/assets/libros/daniel.txt": "9f7a6bd100de1b090389d37976e0aa2e",
"assets/assets/libros/2_cronicas.txt": "26c0ffbb79d0dde9bf24ace4f7a1478d",
"assets/assets/libros/galatas.txt": "dfe7631b6bb9bf8d23beb0210b23baf5",
"assets/assets/libros/hebreos.txt": "714965d4a38a90afe5bd30572c975aae",
"assets/assets/libros/1_corintios.txt": "e2f9a9a88b136c19b5b7530b9a5c5fa6",
"assets/assets/libros/hageo.txt": "125c90357410a62e4b1bc5c9fbb40bcc",
"assets/assets/libros/isaias.txt": "9219bbeebe0f982864754d9bbdd1d9d2",
"assets/assets/libros/salmos.txt": "50eb917767ac9e0e189584c8586d5d02",
"assets/assets/libros/filipenses.txt": "f7bb06a825c354639384068847991e62",
"assets/assets/libros/1_juan.txt": "cb9398b7937602ae9162370b68403fb8",
"assets/assets/libros/apocalipsis.txt": "e5dd0d97df6b03455983da48a6eb3f3c",
"assets/assets/libros/1_timoteo.txt": "81b61692bda1b29e850d67b3949ba1b1",
"assets/assets/libros/lamentaciones.txt": "d13cb311d822b4a8337976232961541a",
"assets/assets/libros/2_timoteo.txt": "8700d7d09ca98617655db2534c6e7d8b",
"assets/assets/libros/romanos.txt": "23e66515620f875a12431cc1efe93a10",
"assets/assets/libros/1_pedro.txt": "dc494a6fbe4669cd4f34df6b1517d716",
"assets/assets/libros/1_tesalonicenses.txt": "d3030749898f6d12f9b17003e45c88ae",
"assets/assets/libros/judas.txt": "587af31f3b574c9abdc916f5fd30b709",
"assets/assets/libros/2_tesalonicenses.txt": "979f14d92f6c82cb1c20e866cdbbba0c",
"assets/assets/libros/efesios.txt": "a7fee7577c8d52f51fd44b547a2a0156",
"assets/assets/libros/jeremias.txt": "a6ea182a943f70f5fa66c2fa2961bf9a",
"canvaskit/skwasm.js": "ac0f73826b925320a1e9b0d3fd7da61c",
"canvaskit/skwasm.js.symbols": "96263e00e3c9bd9cd878ead867c04f3c",
"canvaskit/canvaskit.js.symbols": "efc2cd87d1ff6c586b7d4c7083063a40",
"canvaskit/skwasm.wasm": "828c26a0b1cc8eb1adacbdd0c5e8bcfa",
"canvaskit/chromium/canvaskit.js.symbols": "e115ddcfad5f5b98a90e389433606502",
"canvaskit/chromium/canvaskit.js": "b7ba6d908089f706772b2007c37e6da4",
"canvaskit/chromium/canvaskit.wasm": "ea5ab288728f7200f398f60089048b48",
"canvaskit/canvaskit.js": "26eef3024dbc64886b7f48e1b6fb05cf",
"canvaskit/canvaskit.wasm": "e7602c687313cfac5f495c5eac2fb324",
"canvaskit/skwasm.worker.js": "89990e8c92bcb123999aa81f7e203b1c"};
// The application shell files that are downloaded before a service worker can
// start.
const CORE = ["main.dart.js",
"index.html",
"flutter_bootstrap.js",
"assets/AssetManifest.bin.json",
"assets/FontManifest.json"];

// During install, the TEMP cache is populated with the application shell files.
self.addEventListener("install", (event) => {
  self.skipWaiting();
  return event.waitUntil(
    caches.open(TEMP).then((cache) => {
      return cache.addAll(
        CORE.map((value) => new Request(value, {'cache': 'reload'})));
    })
  );
});
// During activate, the cache is populated with the temp files downloaded in
// install. If this service worker is upgrading from one with a saved
// MANIFEST, then use this to retain unchanged resource files.
self.addEventListener("activate", function(event) {
  return event.waitUntil(async function() {
    try {
      var contentCache = await caches.open(CACHE_NAME);
      var tempCache = await caches.open(TEMP);
      var manifestCache = await caches.open(MANIFEST);
      var manifest = await manifestCache.match('manifest');
      // When there is no prior manifest, clear the entire cache.
      if (!manifest) {
        await caches.delete(CACHE_NAME);
        contentCache = await caches.open(CACHE_NAME);
        for (var request of await tempCache.keys()) {
          var response = await tempCache.match(request);
          await contentCache.put(request, response);
        }
        await caches.delete(TEMP);
        // Save the manifest to make future upgrades efficient.
        await manifestCache.put('manifest', new Response(JSON.stringify(RESOURCES)));
        // Claim client to enable caching on first launch
        self.clients.claim();
        return;
      }
      var oldManifest = await manifest.json();
      var origin = self.location.origin;
      for (var request of await contentCache.keys()) {
        var key = request.url.substring(origin.length + 1);
        if (key == "") {
          key = "/";
        }
        // If a resource from the old manifest is not in the new cache, or if
        // the MD5 sum has changed, delete it. Otherwise the resource is left
        // in the cache and can be reused by the new service worker.
        if (!RESOURCES[key] || RESOURCES[key] != oldManifest[key]) {
          await contentCache.delete(request);
        }
      }
      // Populate the cache with the app shell TEMP files, potentially overwriting
      // cache files preserved above.
      for (var request of await tempCache.keys()) {
        var response = await tempCache.match(request);
        await contentCache.put(request, response);
      }
      await caches.delete(TEMP);
      // Save the manifest to make future upgrades efficient.
      await manifestCache.put('manifest', new Response(JSON.stringify(RESOURCES)));
      // Claim client to enable caching on first launch
      self.clients.claim();
      return;
    } catch (err) {
      // On an unhandled exception the state of the cache cannot be guaranteed.
      console.error('Failed to upgrade service worker: ' + err);
      await caches.delete(CACHE_NAME);
      await caches.delete(TEMP);
      await caches.delete(MANIFEST);
    }
  }());
});
// The fetch handler redirects requests for RESOURCE files to the service
// worker cache.
self.addEventListener("fetch", (event) => {
  if (event.request.method !== 'GET') {
    return;
  }
  var origin = self.location.origin;
  var key = event.request.url.substring(origin.length + 1);
  // Redirect URLs to the index.html
  if (key.indexOf('?v=') != -1) {
    key = key.split('?v=')[0];
  }
  if (event.request.url == origin || event.request.url.startsWith(origin + '/#') || key == '') {
    key = '/';
  }
  // If the URL is not the RESOURCE list then return to signal that the
  // browser should take over.
  if (!RESOURCES[key]) {
    return;
  }
  // If the URL is the index.html, perform an online-first request.
  if (key == '/') {
    return onlineFirst(event);
  }
  event.respondWith(caches.open(CACHE_NAME)
    .then((cache) =>  {
      return cache.match(event.request).then((response) => {
        // Either respond with the cached resource, or perform a fetch and
        // lazily populate the cache only if the resource was successfully fetched.
        return response || fetch(event.request).then((response) => {
          if (response && Boolean(response.ok)) {
            cache.put(event.request, response.clone());
          }
          return response;
        });
      })
    })
  );
});
self.addEventListener('message', (event) => {
  // SkipWaiting can be used to immediately activate a waiting service worker.
  // This will also require a page refresh triggered by the main worker.
  if (event.data === 'skipWaiting') {
    self.skipWaiting();
    return;
  }
  if (event.data === 'downloadOffline') {
    downloadOffline();
    return;
  }
});
// Download offline will check the RESOURCES for all files not in the cache
// and populate them.
async function downloadOffline() {
  var resources = [];
  var contentCache = await caches.open(CACHE_NAME);
  var currentContent = {};
  for (var request of await contentCache.keys()) {
    var key = request.url.substring(origin.length + 1);
    if (key == "") {
      key = "/";
    }
    currentContent[key] = true;
  }
  for (var resourceKey of Object.keys(RESOURCES)) {
    if (!currentContent[resourceKey]) {
      resources.push(resourceKey);
    }
  }
  return contentCache.addAll(resources);
}
// Attempt to download the resource online before falling back to
// the offline cache.
function onlineFirst(event) {
  return event.respondWith(
    fetch(event.request).then((response) => {
      return caches.open(CACHE_NAME).then((cache) => {
        cache.put(event.request, response.clone());
        return response;
      });
    }).catch((error) => {
      return caches.open(CACHE_NAME).then((cache) => {
        return cache.match(event.request).then((response) => {
          if (response != null) {
            return response;
          }
          throw error;
        });
      });
    })
  );
}
