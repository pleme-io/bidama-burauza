# bidama-burauza

burauza (ブラウザ): the browser — what a blue page needs from it, generated: the app manifest, the service worker, and the closed table of browser code a page may run

burauza (ブラウザ): a blue bidama: the browser — what a blue page needs from it, generated

## Use

In a project's Bluefile:

```
source("bidama-burauza", "github:pleme-io/bidama-burauza", "bidamas")
```

Then run `blue lock .` and load it from a `.b` file:

```
use("burauza", ...)
```

## Develop

```
nix flake check
BLUE_PATH=bidamas blue test bidamas/burauza/burauza.b
```

`nix flake update blue` takes a new blue.

## History

Split from pleme-io/blue's `bidamas/burauza` with its history.
