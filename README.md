# php-rapira-example

An example of the Rapira application server in [Dispatcher mode](https://rapira.rs/docs/dispatcher#dispatcher-mode) on PHP 8.5, Alpine, `linux/arm64`.

## Quick start

```sh
make init    # create .env from .env.template with the current UID/GID
make build   # build the dev image
make start
make check   # curl http://127.0.0.1:8000/hello
```

The PHP code stays in memory in Dispatcher mode, so run `make restart` after changing it.

## Load testing

[k6](https://grafana.com/docs/k6/latest/) runs in Docker through the `k6` compose profile, so no local install is needed. Start the environment first.

```sh
make k6.smoke    # 100 requests, all checks must pass
make k6.load     # 1000 RPS for 30s
make k6.stress   # ramp from 1000 to 50000 RPS until the server saturates
```

- `load.js` thresholds: `p(95) < 50ms`, `p(99) < 100ms`, under 1% failed requests, no dropped iterations.
- `stress.js` stops at `p(95) > 50ms`, at 1% failed requests or at 10000 dropped iterations. The `target_rps` metric shows the request rate at which it stopped. Under an arrival-rate executor a saturated system drops iterations rather than queuing them, so dropped iterations are usually the first threshold to fail.

### CPU limits

`APP_CPUS` and `K6_CPUS` in `.env` cap the CPUs of Rapira and k6, so they do not compete for the same cores. k6 spends more CPU per request than Rapira does, so it gets the larger share: with equal shares k6 saturates first and the test measures k6. Check both with `docker stats` during a run: the side near its limit is the bottleneck.

The defaults (1 and 3) fit a Docker VM with 4 CPUs. On Docker Desktop, raise the VM CPU count in its settings before raising the limits.

### Results

Docker Desktop on Apple Silicon, 4-CPU VM, `APP_CPUS=1`, `K6_CPUS=3`, 4 worker processes:

| Test   | Rate                                 | p95     | Failed |
| ------ | ------------------------------------ | ------- | ------ |
| load   | 1000 RPS                             | 3.75 ms | 0%     |
| stress | about 35000 RPS served at saturation | 1.46 ms | 0%     |

At saturation Rapira uses about 90% of its CPU and k6 about 78% of its CPUs. The numbers describe a hello-world handler and include the Docker Desktop network overhead.

## Layout

```
app/
  worker.php              the receive() loop from the documentation
  src/App.php             the handler, created once per worker
benchmarks/k6/
  lib/hello.js            shared request and checks for GET /hello
  smoke.js                100 iterations, every check must pass
  load.js                 1000 RPS for 30s with latency and error thresholds
  stress.js               ramping RPS until the server saturates
docker/rapira/
  Dockerfile              php-embed-builder → rapira-builder → base → prod / dev
  config/rapira.toml      [http] + [http.pool] mode = "dispatcher", processes = 4
  entrypoint.dev.sh       composer install, then run as www-data
```

## Versions

| Component | Version                     |
| --------- | --------------------------- |
| PHP       | 8.5.13 (NTS), Alpine 3.24   |
| Rapira    | 0.9.2                       |
| Rust      | 1.100.0 (build stage only)  |
| Composer  | 2.11.3                      |

## Why Rapira is built from source

- Rapira's prebuilt binaries and images target glibc (Debian). There are none for Alpine (musl).
- Rapira 0.9.2 embeds an NTS PHP through `libphp.so`. The official `php:8.5.13-cli-alpine3.24` image has no embed SAPI, so `php-embed-builder` compiles `libphp.so` from the image's own PHP source with the official configure flags plus `--enable-embed=shared`. The CLI `php` stays the official one.
- `rapira-builder` compiles Rapira from the `v0.9.2` release archive, verified by its SHA-256 checksum. Rapira 0.9.2 needs Rust 1.99 or later (`std::fmt::NumBuffer`).

## Configuration

In Rapira 0.9.2 the worker count key is `http.pool.processes`. Each worker is a separate process that serves one request at a time.

## Documentation

- Dispatcher mode: [English](https://rapira.rs/docs/dispatcher#dispatcher-mode) · [Русский](https://rapira.rs/ru/docs/dispatcher#%D1%80%D0%B5%D0%B6%D0%B8%D0%BC-dispatcher)
- [Configuration](https://rapira.rs/docs/configuration)
- [Installation](https://rapira.rs/docs/intro/installation)
- [Build from source](https://rapira.rs/docs/intro/build-from-source)

## License

[MIT](LICENSE)
