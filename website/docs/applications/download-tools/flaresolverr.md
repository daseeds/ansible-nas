# FlareSolverr

Homepage: [https://github.com/FlareSolverr/FlareSolverr](https://github.com/FlareSolverr/FlareSolverr)

FlareSolverr is a proxy server to bypass Cloudflare and DDoS-GUARD protection. Some Jackett indexers require it.

## Usage

Set `flaresolverr_enabled: true` in your `inventories/<your_inventory>/group_vars/nas.yml` file.

The FlareSolverr API can be accessed from [http://ansible_nas_host_or_ip:8191](http://ansible_nas_host_or_ip:8191).

FlareSolverr launches a Chromium browser and defaults to a 1 GB memory limit. Lower limits can cause browser startup timeouts or OOM kills; override `flaresolverr_memory` only if you have verified enough memory for Chromium.
