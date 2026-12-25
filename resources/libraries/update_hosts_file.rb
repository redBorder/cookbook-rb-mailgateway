module RbMailgateway
  module Helpers
    require 'resolv'
    require 'yaml'

    IPV4_REGEX = /\A(\d{1,3}\.){3}\d{1,3}\z/.freeze
    IPV6_REGEX = /\A(?:[A-Fa-f0-9]{1,4}:){7}[A-Fa-f0-9]{1,4}\z/.freeze
    DNS_REGEX = /\A[a-zA-Z0-9-]+\.[a-zA-Z0-9\-.]+\z/.freeze

    # Names of the manager services the gateway uses, served by nginx in every
    # manager: chef (erchef), s3 (attachments), http2k (events), redborder-hub
    # (satellite) and rb-reputation (reputation cache)
    NGINX_SERVICES = %w(erchef s3 http2k webui redborder-hub rb-reputation).freeze

    def manager_to_ip(str)
      return str if str.match?(IPV4_REGEX) || str.match?(IPV6_REGEX)
      return Resolv.getaddress(str).to_s if str.match?(DNS_REGEX)

      nil
    rescue Resolv::ResolvError
      nil
    end

    # Address of the manager the gateway is registered to: webui_host in manager
    # mode, cloud_address in proxy mode (rb_setup_wizard, /etc/redborder/rb_init_conf.yml)
    def manager_registration_ip
      return node['redborder']['resolve_host'] if node.dig('redborder', 'resolve_host')

      init_conf = begin
                    YAML.safe_load(::File.read('/etc/redborder/rb_init_conf.yml')) || {}
                  rescue StandardError
                    {}
                  end
      address = node.dig('redborder', 'manager_registration_ip') || init_conf['webui_host'] || init_conf['cloud_address']
      return if address.nil? || address.to_s.empty?

      ip = manager_to_ip(address.to_s)
      node.normal['redborder']['resolve_host'] = ip if ip
      ip
    end

    def manager_nodes
      nodes = Hash.new { |h, k| h[k] = [] }
      search(:node, 'is_manager:true', filter_result: { 'ip' => ['ipaddress'], 'name' => ['name'] }) do |result|
        nodes[result['ip']] << "#{result['name']}.node" if result['ip'] && result['name']
      end
      nodes
    rescue StandardError => e
      Chef::Log.warn("Cannot search the manager nodes for /etc/hosts: #{e.message}")
      {}
    end

    # Map of ip => names for the hosts template: the local services in
    # 127.0.0.1, the manager nodes (<name>.node), and the manager services
    # through the registration manager. Not through the virtual ip of nginx
    # (ipvirtual-external-nginx): keepalived balances it with IPVS in every
    # manager, and a client that each manager persists to the other one loops
    # between them.
    def update_hosts_file
      hosts = Hash.new { |h, k| h[k] = [] }
      local_services = (node.dig('redborder', 'systemdservices') || {}).values.flatten.map { |s| "#{s}.service" }
      hosts['127.0.0.1'] = %w(localhost localhost.localdomain localhost4 localhost4.localdomain4) + local_services
      hosts['::1'] = %w(localhost localhost.localdomain localhost6 localhost6.localdomain6)

      manager_ip = manager_registration_ip
      return hosts if manager_ip.nil?

      cdomain = node['redborder']['cdomain']
      manager_nodes.each { |ip, names| hosts[ip].concat(names) }

      # rb-register adds <node>.node to the manager line: keep it, as rb-ips does
      hosts[manager_ip] << "#{node.name}.node"
      hosts[manager_ip] << cdomain
      hosts[manager_ip].concat(["data.#{cdomain}", "rbookshelf.s3.#{cdomain}", 'erchef.service', 's3.service', 'webui.service'])

      NGINX_SERVICES.each do |service|
        hosts[manager_ip].concat(["#{service}.#{cdomain}", "#{service}.service.#{cdomain}"])
      end

      hosts.transform_values(&:uniq)
    end
  end
end
