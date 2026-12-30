cookbook-rb-mailgateway CHANGELOG
===============

## 1.4.3

  - Miguel Negrón
    - [15d2580] Merge pull request #17 from redBorder/improvement/#28026_cookbook_sbom_deps
  - manegron
    - [e6b5a95] Add the cookbook dependencies and the installed packages to the SBOM

## 1.4.2

  - Miguel Negrón
    - [5d4b66f] Merge pull request #16 from redBorder/improvement/#28023_actions_node24
  - manegron
    - [58d8c2d] Update the pinned actions to their Node 24 versions

## 1.4.1

  - Miguel Negrón
    - [7402f66] Merge pull request #12 from redBorder/improvement/#27985_pin_ci_tools
  - manegron
    - [068beb4] Pin the CI tools and restrict the workflow token

## 1.4.0

  - Miguel Negrón
    - [b8e940d] Merge pull request #11 from redBorder/improvement/#27955_sudoers_monitor
  - manegron
    - [6abca1a] Remove the sudoers entries of redborder-monitor

## 1.3.3

  - Miguel Negrón
    - [5738384] Merge pull request #10 from redBorder/bugfix/#27943_monitor_http2k_snmpd
  - manegron
    - [4fb208a] Send redborder-monitor through http2k and configure snmpd on the gateway

## 1.3.2

  - Miguel Negrón
    - [22332fe] Merge pull request #9 from redBorder/feature/sbom
  - manegron
    - [22332fe] Generate the SBOM and the vulnerability report of each release

## 1.3.1

  - Miguel Negrón
    - [ebf3272] Merge pull request #8 from redBorder/bugfix/redis_noeviction
  - manegron
    - [4e08a68] Do not let redis evict the quarantine records

## 1.3.0

  - Miguel Negrón
    - [c32accf] Merge pull request #7 from redBorder/feature/mail_filter
  - manegron
    - [c32accf] Merge pull request #7 from redBorder/feature/mail_filter
    - [a67a123] Fix the cookstyle offenses
    - [fc19760] Configure the mail filter, postfix, redis and the satellite in the mail gateways

## 1.2.0

  - Miguel Negrón
    - [f96b587] Merge pull request #6 from redBorder/improvement/#27550_add_redborder_logo_to_motd
  - manegron
    - [f96b587] Merge pull request #6 from redBorder/improvement/#27550_add_redborder_logo_to_motd
    - [f0a28ed] Add redborder logo and docs link to motd

## 1.1.0

  - manegron
    - [d482a93] Enable firewall, redborder-monitor and cgroups by default

## 1.0.0

  - manegron
    - [103a390] Update RPM workflow
    - [bcd3f45] Merge pull request #5 from redBorder/improvement/#27292_migrate_to_cinc
    - [b28bd5b] Migrate to cinc
  - Miguel Negrón
    - [bcd3f45] Merge pull request #5 from redBorder/improvement/#27292_migrate_to_cinc

## 0.2.0

  - Miguel Negrón
    - [38ac14a] Merge pull request #4 from redBorder/improvement/#26867_reduce_chef_server_queries
  - manegron
    - [38ac14a] Merge pull request #4 from redBorder/improvement/#26867_reduce_chef_server_queries
    - [f906566] Reduce chef server queries

## 0.1.1

  - manegron
    - [828671a] Upload cookbook only if opscode-erchef is active

## 0.1.0

  - manegron
    - [eeeaffa] Always update services.json

## 0.0.2

  - vimesa
    - [b9bce0f] First version of cookbook-rb-mailgateway

## 0.0.1
- [Vicente Mesa] - Initial release of mailgateway
