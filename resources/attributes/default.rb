# require 'set' TODO: refactor to this

# general
default['redborder']['cdomain'] = 'redborder.cluster'
default['redborder']['organization_uuid'] = nil
default['redborder']['organizations'] = []
default['redborder']['locations'] = %w(namespace namespace_uuid organization organization_uuid service_provider service_provider_uuid deployment deployment_uuid market market_uuid campus campus_uuid building building_uuid floor floor_uuid)
default['redborder']['repo'] = {}
default['redborder']['repo']['version'] = nil

# The gateway reaches the manager only through nginx (http2k, erchef, s3...), never
# Kafka: as a cloud sensor, redborder-monitor and snmptrapd send through http2k
default['redborder']['cloud'] = true

# default['redborder']['mailgateway']['insecure'] = true

# chef-client
default['chef-client']['interval'] = 300
default['chef-client']['splay'] = 100
default['chef-client']['options'] = ''

# kafka
default['redborder']['kafka']['port'] = 9092
default['redborder']['kafka']['logdir'] = '/var/log/kafka'
default['redborder']['kafka']['host_index'] = 0

# zookeeper
default['redborder']['zookeeper']['zk_hosts'] = ''
default['redborder']['zookeeper']['port'] = 2181

# memory
default['redborder']['memory_services'] = {}
default['redborder']['memory_services']['chef-server'] = { 'count': 10, 'memory': 0 }
default['redborder']['memory_services']['redborder-monitor'] = { 'count': 5, 'memory': 0, 'max_limit': 500000 }
default['redborder']['memory_services']['snmp'] = { 'count': 5, 'memory': 0, 'max_limit': 10000 }

default['redborder']['memory_services']['redis'] = { 'count': 5, 'memory': 0, 'max_limit': 1048576 }
default['redborder']['memory_services']['redborder-satellite'] = { 'count': 5, 'memory': 0 }

default['redborder']['services'] = {}
default['redborder']['services']['chef-client'] = true
default['redborder']['services']['firewall'] = true
default['redborder']['services']['redborder-monitor'] = true
# snmpd: the SNMP monitors of redborder-monitor read the gateway itself (127.0.0.1)
default['redborder']['services']['snmp'] = true
default['redborder']['services']['postfix'] = true
default['redborder']['services']['redis'] = true
default['redborder']['services']['redborder-satellite'] = true

default['redborder']['systemdservices']['chef-client'] = ['chef-client']
default['redborder']['systemdservices']['firewall'] = ['firewalld']
default['redborder']['systemdservices']['redborder-monitor'] = ['redborder-monitor']
default['redborder']['systemdservices']['snmp'] = ['snmpd']
default['redborder']['systemdservices']['postfix'] = ['postfix']
default['redborder']['systemdservices']['redis'] = ['redis']
default['redborder']['systemdservices']['redborder-satellite'] = ['redborder-satellite']

# Mail filter (redborder-mailgateway). The webui writes redborder.mailrelay in the
# role of the sensor (relay domains, relay host, limits, timeouts) and in the
# gateway-sensor role (white and black lists of senders, file filter policy)
default['redborder']['mailrelay']['relay_domains'] = []
default['redborder']['mailrelay']['relay_host'] = ''
default['redborder']['mailrelay']['message_size_limit'] = '0'
default['redborder']['mailrelay']['maxproc'] = '50'
# may: TLS when the client offers it. encrypt (legacy) refuses clients without TLS
default['redborder']['mailrelay']['smtpd_tls_security_level'] = 'may'
default['redborder']['mailrelay']['smtp_tls_security_level'] = 'may'
default['redborder']['mailrelay']['spool_dir'] = '/var/spool/rb_mail_filter'
default['redborder']['mailrelay']['log_dir'] = '/var/log/rb_mail_gateway'
default['redborder']['mailrelay']['mail_dissection_conf']['query_timeout'] = '60'
default['redborder']['mailrelay']['mail_dissection_conf']['detained_timeout'] = '120'
default['redborder']['mailrelay']['mail_dissection_conf']['score'] = '100'
# local: only the local cache (rb_sync_mail_cache). api, api+, local+api: also rb-reputation
default['redborder']['mailrelay']['mail_dissection_conf']['cache_query_method'] = 'local'
default['redborder']['mailrelay']['mail_dissection_conf']['cache_query_type'] = %w(hash url ip)
default['redborder']['mailrelay']['mail_dissection_conf']['sender']['whitelist'] = []
default['redborder']['mailrelay']['mail_dissection_conf']['sender']['blacklist'] = []
# {offset, content (hex bytes), action (filter|drop), msg}, from the webui file filter policy
default['redborder']['mailrelay']['mail_dissection_conf']['filetype'] = []
# Attachments that match no filetype: filter (analyse them) or ignore
default['redborder']['mailrelay']['mail_dissection_conf']['default_file_action'] = 'filter'
# Size limits in MB (0: no limit): file drops the attachment, s3 does not upload it
default['redborder']['mailrelay']['mail_dissection_conf']['size']['file'] = 0
default['redborder']['mailrelay']['mail_dissection_conf']['size']['s3'] = 0
default['redborder']['mailrelay']['quarantine']['timeout'] = '7'
default['redborder']['mailrelay']['sync_cache']['logs_stored'] = '7'
# Sync of the reputation cache every cron_minutes minutes (cron_hours is kept for the webui)
default['redborder']['mailrelay']['cron_minutes'] = '30'
default['redborder']['mailrelay']['cron_hours'] = '*'
