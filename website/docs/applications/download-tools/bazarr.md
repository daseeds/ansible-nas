---
title: "Bazarr"
---

Homepage: [https://github.com/morpheus65535/bazarr](https://github.com/morpheus65535/bazarr)

Bazarr is a companion application to Sonarr and Radarr. It manages and downloads subtitles based on your requirements. You define your preferences by TV show or movie and Bazarr takes care of everything for you.

## Usage

Set `bazarr_enabled: true` in your `inventories/<your_inventory>/group_vars/nas.yml` file.

Bazarr joins the shared media-stack layout: its container mounts the host
`media_stack_data_root` at `/data`, so movie and TV libraries are available at
`/data/movies` and `/data/tv`, matching Radarr and Sonarr. It runs with the
configured `media_stack_user_id` / `media_stack_group_id` by default, which must
have read and write access to the corresponding host media directories.

## Specific Configuration

Follow the [Wiki](https://github.com/morpheus65535/bazarr/wiki) for connecting to Sonarr and Radarr.
