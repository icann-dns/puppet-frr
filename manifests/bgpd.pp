# @summary bgpd class
# @param my_asn The local ASN number
# @param router_id The router_id
# @param enable if to enable bgpd
# @param networks4 List of v4 networks to advertise
# @param failsafe_networks4 List of v4 failsafe networks to advertise
# @param networks6 List of v6 networks to advertise
# @param failsafe_networks6 List of v6 failsafe networks to advertise
# @param rejected_v4 list of v4 networks to reject
# @param rejected_v6 list of v6 networks to reject
# @param reject_bogons_v4 list of v4 bogons to reject
# @param reject_bogons_v6 list of v6 bogons to reject
# @param failover_server If this is a failover server
# @param enable_advertisements weather we should advertise bgp networks
# @param enable_advertisements_v4 weather we should advertise bgp v4networks
# @param enable_advertisements_v6 weather we should advertise bgp v6networks
# @param disable_import_check disable import check
# @param bgpd_cmd location of bgp config comand
# @param debug_bgp Debug options
# @param fib_update update the local fib
# @param vty_bind The IP address to bind the vtysh interface to
# @param listen A list of IP addresses to listen on for BGP
# @param peers A hash of peers
class frr::bgpd (
  Integer[1, 4294967295]               $my_asn,
  Stdlib::IP::Address::V4              $router_id,
  Boolean                              $enable                   = true,
  Array[Stdlib::IP::Address::V4::CIDR] $networks4                = [],
  Array[Stdlib::IP::Address::V4::CIDR] $failsafe_networks4       = [],
  Array[Stdlib::IP::Address::V6::CIDR] $networks6                = [],
  Array[Stdlib::IP::Address::V6::CIDR] $failsafe_networks6       = [],
  Array[Stdlib::IP::Address::V4::CIDR] $rejected_v4              = [],
  Array[Stdlib::IP::Address::V6::CIDR] $rejected_v6              = [],
  Boolean                              $reject_bogons_v4         = true,
  Boolean                              $reject_bogons_v6         = true,
  Boolean                              $failover_server          = false,
  Boolean                              $enable_advertisements    = true,
  Boolean                              $enable_advertisements_v4 = true,
  Boolean                              $enable_advertisements_v6 = true,
  Boolean                              $disable_import_check     = true,
  Stdlib::Absolutepath                 $bgpd_cmd                 = '/usr/lib/frr/bgpd',
  Array[Frr::Debug_bgp]                $debug_bgp                = [],
  Boolean                              $fib_update               = true,
  Stdlib::IP::Address                  $vty_bind                 = '127.0.0.1',
  Array[Stdlib::IP::Address]           $listen                   = [],
  Hash                                 $peers                    = {},
) {
  include frr
  $conf_file = $frr::conf_file
  $v4_netwokrs = ($networks4 + $failsafe_networks4).map |$network| {
    "  network ${network}"
  }.join("\n")
  $v6_networks = ($networks6 + $failsafe_networks6).map |$network| {
    "  network ${network}"
  }.join("\n")

  $_listen = $listen.map |$ip| { "-l ${ip}" }.join(' ')
  $bgpd_options = "\"   -A ${vty_bind} ${_listen}\""
  ini_setting {
    default:
      path    => '/etc/frr/daemons',
      section => '',
      notify  => Service[$frr::service],
      require => Package[$frr::package];
    'bgpd':
      setting => 'bgpd',
      value   => $enable.bool2str('yes', 'no');
    'bgpd_options':
      setting => 'bgpd_options',
      value   => $bgpd_options;
  }
  concat::fragment { 'frr_bgpd_head':
    target  => $conf_file,
    content => template('frr/bgpd.conf.head.erb'),
    order   => '20',
  }
  concat::fragment { 'frr_bgpd_v4head':
    target  => $conf_file,
    content => "!\n address-family ipv4 unicast\n",
    order   => '35',
  }
  concat::fragment { 'frr_bgpd_v4foot':
    target  => $conf_file,
    content => "${v4_netwokrs}\n!\n  exit-address-family\n",
    order   => '39',
  }
  concat::fragment { 'frr_bgpd_v6head':
    target  => $conf_file,
    content => "!\n address-family ipv6\n",
    order   => '40',
  }
  concat::fragment { 'frr_bgpd_v6foot':
    target  => $conf_file,
    content => "${v6_networks}\n!\n  exit-address-family\n",
    order   => '60',
  }
  concat::fragment { 'frr_bgpd_acl':
    target  => $conf_file,
    content => template('frr/bgpd.conf.acl.erb'),
    order   => '80',
  }
  concat::fragment { 'frr_bgpd_foot':
    target  => $conf_file,
    content => "line vty\n!\n",
    order   => '99',
  }
  $peers.each |$peer_title, $peer_config| {
    frr::bgpd::peer { String($peer_title):
      * => $peer_config,
    }
  }
}
