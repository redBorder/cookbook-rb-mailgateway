# frozen_string_literal: true

name             'rb-mailgateway'
maintainer       'Eneo Tecnología S.L.'
maintainer_email 'git@redborder.com'
license          'AGPL-3.0'
description      'Installs/Configures redborder mailgateway'
version          '1.4.3'

depends 'rb-common'
depends 'rb-selinux'
depends 'rbmonitor'
depends 'snmp'
depends 'rb-firewall'
depends 'rbcgroup'
depends 'rb-hub-satellite'
