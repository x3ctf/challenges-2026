x3 Renderer
===========

Description
-----------
A Markdown renderer that takes up to 60 characters from the URL fragment, renders them with
`marked`, cleans the result with a small custom sanitizer and shows it. An admin bot keeps the
flag in a readable `SameSite=Lax` cookie for the renderer's URL and visits any URL you give it.

The sanitizer removes a list of dangerous tags and every attribute whose name starts with `on`,
plus `javascript:` URLs in `href`/`src`. It parses into an inert `<template>`, so nothing runs
before it finishes.

Solution
--------
1. **DOM clobbering the sanitizer.** It iterates `element.attributes`. Inside a `<form>`, an
   `<img id=attributes>` clobbers `form.attributes`, so the loop sees no attributes and the
   form's event handler survives:

   ```html
   <form id=z tabindex=0 onblur=EXPR><img id=attributes>
   ```

   The template leaves exactly 11 characters for `EXPR`.

2. **Triggering it.** The page renders the fragment once on load. Navigating the same iframe to
   `#z` afterwards focuses the form, and calling `frame.contentWindow.blur()` from the parent fires
   `onblur`. No user interaction is needed.

3. **Escaping the 11-character limit.** Inline handlers resolve names through the form first
   (`name` is `form.name`, not `window.name`), so `eval(name)` does not work. Instead, several
   iframes run short expressions that pass window references between each other through their
   names (`top.A.x=top`, `x.B.x=x[0]`, `x.d=x.name`, ...). The final one runs `x.eval(x.d)`, which
   evaluates the full JavaScript stored in the `name` of a "storage" iframe of the challenge.

4. **Reading the cookie.** The storage iframe is a cross-site frame, so the `Lax` cookie is not
   visible to it. It opens an `about:blank` popup, navigates that popup to the renderer
   (same origin, top-level, so the cookie is readable), polls `w.document.cookie` and sends it to
   the attacker.

`attacker.html` is the exploit page. `exploit.mjs` serves it, sends the bot to it and prints the
leaked flag.

Running it
----------
Start `source/` (or `handout/`) with `docker compose up --build`, then from this folder:

```sh
./run.sh
```

Locally the renderer is `http://challenge/`. Remotely it is the instance's public HTTPS URL, so pass
that as `CHALLENGE_URL`, and make the exploit server reachable over HTTPS (`ATTACKER_URL`): the
flag is sent from inside the HTTPS renderer, where a plain `http://` receiver is blocked as mixed
content.

```sh
./run.sh https://<bot-url> https://<your-https-tunnel> https://<renderer-url>/ bridge
```
