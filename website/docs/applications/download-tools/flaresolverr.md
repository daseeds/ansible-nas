# FlareSolverr

Homepage: [https://github.com/FlareSolverr/FlareSolverr](https://github.com/FlareSolverr/FlareSolverr)

FlareSolverr is a proxy server to bypass Cloudflare and DDoS-GUARD protection. Some Jackett indexers require it.

## Usage

Set `flaresolverr_enabled: true` in your `inventories/<your_inventory>/group_vars/nas.yml` file.

The FlareSolverr API can be accessed from [http://ansible_nas_host_or_ip:8191](http://ansible_nas_host_or_ip:8191).

FlareSolverr launches a Chromium browser and defaults to a 1 GB memory limit with a 2 GB memory-plus-swap limit. Lower limits can cause browser startup timeouts or OOM kills; override `flaresolverr_memory` and `flaresolverr_memory_swap` only if you have verified enough memory for Chromium and keep `flaresolverr_memory_swap` at least as large as `flaresolverr_memory`.

When FlareSolverr fetches indexer pages for a VPN-routed Prowlarr instance,
route it through the same network namespace and DNS resolver. For example, in
the deployment inventory:

```yaml
flaresolverr_network_mode: "container:prowlarr-vpn"
flaresolverr_resolv_conf_path: "{{ docker_home }}/prowlarr-vpn/resolv.conf"
```

In that mode no host port is published for FlareSolverr; Prowlarr reaches it
through `127.0.0.1:8191` in the shared namespace. During deployment the Prowlarr
role must run before the FlareSolverr role so the gateway and resolver file
exist.
