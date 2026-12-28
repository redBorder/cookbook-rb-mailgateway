# Cookbook:: mailgateway
# Recipe:: configure_mail
# Copyright:: 2026, redborder
# License:: Affero General Public License, Version 3

# Mail filter of the gateway: postfix passes the mail that comes by smtp through
# rb_mail_filter.sh (redborder-mailgateway), which analyses it with
# rb_mail_dissection against the local reputation cache (redis) and sends the
# result to the manager through http2k. The mails in quarantine are managed
# from the webui through redborder-satellite (rb_mail_quarantine).

require 'json'

extend RbMailgateway::Helpers

mailgateway_services = mailgateway_services()
mailrelay = node['redborder']['mailrelay']
cdomain = node['redborder']['cdomain']
filter_user = 'rb_filter'
spool_dir = mailrelay['spool_dir']
log_dir = mailrelay['log_dir']
filter_script = '/usr/lib/redborder/bin/rb_mail_filter.sh'
config_file = '/etc/redborder/mailgateway.yml'

# rb-reputation only runs in the managers with the malware module
reputation_enabled =
  begin
    search(:node, 'is_manager:true').any? { |m| m.dig('redborder', 'services', 'rb-reputation') }
  rescue StandardError
    false
  end

s3_secrets =
  begin
    data_bag_item('rBglobal', 'malware-bucket').to_hash
  rescue StandardError
    {}
  end

group filter_user do
  system true
end

user filter_user do
  comment 'redborder mail filter'
  gid filter_user
  system true
  shell '/sbin/nologin'
  home spool_dir
  manage_home false
end

[spool_dir, log_dir].each do |dir|
  directory dir do
    owner filter_user
    group filter_user
    mode '0750'
  end

  # The postfix pipe runs in postfix_pipe_t, which can write mail_spool_t (and
  # connect to any tcp port: redis, http2k, s3, rb-reputation), but not the
  # var_spool_t and var_log_t the directories get by default.
  fcontext = "#{dir}(/.*)?"
  execute "selinux_fcontext_#{dir}" do
    command "semanage fcontext -a -t mail_spool_t '#{fcontext}' && restorecon -R #{dir}"
    only_if 'selinuxenabled'
    not_if "semanage fcontext -l -C | grep -qF '#{fcontext}'"
  end

  execute "selinux_restorecon_#{dir}" do
    command "restorecon -R #{dir}"
    only_if 'selinuxenabled'
    not_if "ls -dZ #{dir} | grep -q ':mail_spool_t:'"
  end
end

# s3_malware_host comes in virtual host style (<bucket>.s3.service.<cdomain>) and
# without scheme: the filter uploads in path style to the s3 service
s3_bucket = s3_secrets['s3_malware_bucket'].to_s.empty? ? 'malware' : s3_secrets['s3_malware_bucket']
s3_host = s3_secrets['s3_malware_host'].to_s.sub(%r{\Ahttps?://}, '').sub(%r{/.*\z}, '')
s3_host = s3_host.sub(/\A#{Regexp.escape(s3_bucket)}\./, '')
s3_host = "s3.service.#{cdomain}" if s3_host.empty?

dissection = mailrelay['mail_dissection_conf'].to_hash
config = {
  'sensor_uuid' => node['redborder']['sensor_uuid'],
  'sensor_name' => node.name,
  'sensor_ip' => node['ipaddress'],
  'relay_host' => mailrelay['relay_host'].to_s,
  'http2k_url' => "https://http2k.#{cdomain}/rbdata/#{node['redborder']['sensor_uuid']}",
  'reputation_url' => reputation_enabled ? "https://rb-reputation.#{cdomain}/reputation/v1/malware" : '',
  'spool_dir' => spool_dir,
  'log_file' => "#{log_dir}/mail_filter.log",
  'quarantine_log_file' => "#{log_dir}/mail_quarantine.log",
  'sync_log_file' => "#{log_dir}/sync_mail_cache.log",
  'redis' => { 'host' => '127.0.0.1', 'port' => 6379 },
  's3' => {
    'endpoint' => "https://#{s3_host}",
    'bucket' => s3_bucket,
    'access_key_id' => s3_secrets['s3_malware_access_key_id'],
    'secret_access_key' => s3_secrets['s3_malware_secret_key_id'],
  },
  'dissection' => dissection.merge(
    'score' => dissection['score'].to_i,
    'query_timeout' => dissection['query_timeout'].to_i,
    'detained_timeout' => dissection['detained_timeout'].to_i
  ),
}

template config_file do
  source 'mailgateway.yml.erb'
  owner 'root'
  group filter_user
  mode '0640'
  sensitive true
  # Plain hashes: the node attributes would be dumped as ruby objects
  variables(config: JSON.parse(config.to_json))
end

# Postfix
relay_host = mailrelay['relay_host'].to_s.strip
relayhost = relay_host.match?(/\A[\d.]+(:\d+)?\z/) ? relay_host.sub(/\A([\d.]+)/, '[\1]') : relay_host

template '/etc/postfix/main.cf' do
  source 'postfix_main.cf.erb'
  owner 'root'
  group 'root'
  mode '0644'
  variables(
    myhostname: "#{node['hostname']}.#{cdomain}",
    relay_domains: Array(mailrelay['relay_domains']).map(&:to_s).reject(&:empty?).uniq,
    relayhost: relayhost,
    message_size_limit: mailrelay['message_size_limit'].to_s.strip.to_i,
    maxproc: mailrelay['maxproc'].to_s.strip.to_i.clamp(1, 1000),
    smtpd_tls_security_level: mailrelay['smtpd_tls_security_level'],
    smtp_tls_security_level: mailrelay['smtp_tls_security_level']
  )
  notifies :reload, 'service[postfix]', :delayed if mailgateway_services['postfix']
end

template '/etc/postfix/master.cf' do
  source 'postfix_master.cf.erb'
  owner 'root'
  group 'root'
  mode '0644'
  variables(
    maxproc: mailrelay['maxproc'].to_s.strip.to_i.clamp(1, 1000),
    filter_user: filter_user,
    filter_script: filter_script
  )
  notifies :reload, 'service[postfix]', :delayed if mailgateway_services['postfix']
end

# Redis: the local reputation cache and the quarantine list. The memory limit
# goes in a drop-in, so the redis.conf of the package is not changed.
# noeviction: the quarantine records (db 3) have no TTL, and evicting one left
# its mail in the spool, out of the list and of the daily timeout. volatile-lru
# would be the same (the cache keys have no TTL either): when redis is full the
# writes fail (the sync of the cache logs it) instead of deleting records.
redis_memory_kb = node['redborder']['memory_services']['redis']['memory'].to_i
redis_memory_kb = 262_144 if redis_memory_kb <= 0

{ 'postfix' => "[Service]\nRestart=on-failure\nRestartSec=5\n",
  'redis' => "[Service]\nRestart=on-failure\nRestartSec=5\nExecStart=\n" \
             'ExecStart=/usr/bin/redis-server /etc/redis/redis.conf --daemonize no --supervised systemd ' \
             "--maxmemory #{redis_memory_kb}kb --maxmemory-policy noeviction\n" }.each do |svc, content|
  directory "/etc/systemd/system/#{svc}.service.d"

  file "/etc/systemd/system/#{svc}.service.d/20-rb-mailgateway.conf" do
    content "# Generated by Chef (cookbook-rb-mailgateway)\n#{content}"
    notifies :run, 'execute[mailgateway_daemon_reload]', :immediately
    notifies :restart, "service[#{svc}]", :delayed if mailgateway_services[svc]
  end
end

execute 'mailgateway_daemon_reload' do
  command 'systemctl daemon-reload'
  action :nothing
end

%w(redis postfix).each do |svc|
  service svc do
    supports status: true, restart: true, reload: (svc == 'postfix')
    action mailgateway_services[svc] ? [:enable, :start] : [:stop, :disable]
  end
end

# Timers: the sync of the reputation cache and the timeout of the quarantine.
# cron_minutes and cron_hours (webui) were the */N fields of the legacy cron.
cron_field = lambda do |value, max|
  n = value.to_s.strip.to_i
  value.to_s.strip == '*' || n <= 0 || n > max ? '*' : "0/#{n}"
end
sync_calendar = "*-*-* #{cron_field.call(mailrelay['cron_hours'], 23)}:#{cron_field.call(mailrelay['cron_minutes'], 59)}:00"
timers = {
  'rb-sync-mail-cache' => {
    'description' => 'Sync the reputation cache of the mail gateway',
    'exec' => '/usr/lib/redborder/bin/rb_sync_mail_cache --incremental',
    'timer' => { 'OnCalendar' => sync_calendar, 'RandomizedDelaySec' => '60' },
    'enabled' => reputation_enabled && mailgateway_services['postfix'],
  },
  'rb-mail-quarantine-timeout' => {
    'description' => 'Drop the mails that have been in quarantine for too long',
    'exec' => "/usr/lib/redborder/bin/rb_mail_quarantine --timeout #{mailrelay['quarantine']['timeout'].to_s.strip.to_i.clamp(1, 3650)}",
    'timer' => { 'OnCalendar' => '*-*-* 01:00:00', 'Persistent' => 'true' },
    'enabled' => mailgateway_services['postfix'],
  },
}

timers.each do |name, t|
  systemd_unit "#{name}.service" do
    content(
      'Unit' => { 'Description' => t['description'], 'After' => 'redis.service' },
      'Service' => { 'Type' => 'oneshot', 'User' => filter_user, 'ExecStart' => t['exec'] }
    )
    action :create
  end

  systemd_unit "#{name}.timer" do
    content(
      'Unit' => { 'Description' => t['description'] },
      'Timer' => t['timer'],
      'Install' => { 'WantedBy' => 'timers.target' }
    )
    action t['enabled'] ? [:create, :enable, :start] : [:create, :stop, :disable]
  end
end

template '/etc/logrotate.d/rb_mail_gateway' do
  source 'rb_mail_gateway_logrotate.erb'
  owner 'root'
  group 'root'
  mode '0644'
  variables(log_dir: log_dir, rotate: mailrelay['sync_cache']['logs_stored'].to_s.strip.to_i.clamp(1, 365))
end

# Satellite: the webui manages the quarantine through redborder-hub. The token
# of the hub cluster is only used to enrol the key of the satellite.
hub_registration =
  begin
    data_bag_item('rBglobal', 'hub').to_hash
  rescue StandardError
    {}
  end

rbsat_config 'Configure redborder-satellite' do
  auth_token hub_registration['registration_token'].to_s
  mail_quarantine true
  action mailgateway_services['redborder-satellite'] ? :add : :remove
end
