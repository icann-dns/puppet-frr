# frozen_string_literal: true

require 'spec_helper_acceptance'

describe 'frr class' do
  context 'defaults' do
    let(:pp) { 'class {\'::frr\': }' }

    it 'work with no errors' do
      apply_manifest(pp, catch_failures: true)
    end

    it 'clean run' do
      expect(apply_manifest(pp, catch_failures: true).exit_code).to eq 0
    end

    describe service('frr') do
      it { is_expected.to be_running }
    end
  end

  context 'basic IPv4 peer' do
    let(:pp) do
      <<-EOF
      class { '::frr': }
      class { '::frr::bgpd':
        my_asn => 64496,
        router_id => '192.0.2.1',
        networks4 => [ '192.0.2.0/24'],
        reject_bogons_v4 => false,
        reject_bogons_v6 => false,
        peers => {
          '64497' => {
            'addr4' => ['192.0.2.2'],
            'desc'  => 'TEST Network'
            }
        }
      }
      EOF
    end

    it 'work with no errors' do
      apply_manifest(pp, catch_failures: true)
    end

    it 'clean work with no errors' do
      expect(apply_manifest(pp, catch_failures: true).exit_code).to eq 0
    end

    describe service('frr') do
      it { is_expected.to be_running }
    end

    describe process('bgpd') do
      its(:user) { is_expected.to eq 'frr' }
      it { is_expected.to be_running }
    end

    describe port(179) do
      it { is_expected.to be_listening }
    end

    describe command('vtysh -c \'show ip bgp sum\'') do
      its(:stdout) { is_expected.to match(%r{192.0.2.2\s+4\s+64497}) }
    end

    describe command('vtysh -c \'show ipv6 bgp sum\'') do
      its(:stdout) { is_expected.to match(%r{No IPv6 neighbor is configured}) }
    end
  end

  context 'basic IPv6 peer' do
    let(:pp) do
      <<-EOF
      class { '::frr': }
      class { '::frr::bgpd':
        my_asn => 64496,
        router_id => '192.0.2.1',
        networks6 => [ '2001:DB8::/48'],
        reject_bogons_v4 => false,
        reject_bogons_v6 => false,
        peers => {
          '64497' => {
            'addr6' => ['2001:DB8::2'],
            'desc'  => 'TEST Network'
            }
        }
      }
      EOF
    end

    it 'work with no errors' do
      apply_manifest(pp, catch_failures: true)
    end

    it 'clean work with no errors' do
      expect(apply_manifest(pp, catch_failures: true).exit_code).to eq 0
    end

    describe service('frr') do
      it { is_expected.to be_running }
    end

    describe process('bgpd') do
      its(:user) { is_expected.to eq 'frr' }
      it { is_expected.to be_running }
    end

    describe port(179) do
      it { is_expected.to be_listening }
    end

    describe command('vtysh -c \'show ip bgp sum\'') do
      its(:stdout) { is_expected.to match(%r{No IPv4 neighbor is configured}) }
    end

    describe command('vtysh -c \'show ipv6 bgp sum\'') do
      its(:stdout) { is_expected.to match(%r{2001:DB8::2\s+4\s+64497}i) }
    end
  end

  context 'basic IPv6 & IPv4 peers' do
    let(:pp) do
      <<-EOF
      class { '::frr': }
      class { '::frr::bgpd':
        my_asn => 64496,
        router_id => '192.0.2.1',
        networks4 => [ '192.0.2.0/24'],
        networks6 => [ '2001:DB8::/48'],
        reject_bogons_v4 => false,
        reject_bogons_v6 => false,
        peers => {
          '64497' => {
            'addr4' => ['192.0.2.2'],
            'addr6' => ['2001:DB8::2'],
            'desc'  => 'TEST Network'
            }
        }
      }
      EOF
    end

    it 'work with no errors' do
      apply_manifest(pp, catch_failures: true)
    end

    it 'clean work with no errors' do
      expect(apply_manifest(pp, catch_failures: true).exit_code).to eq 0
    end

    describe service('frr') do
      it { is_expected.to be_running }
    end

    describe process('bgpd') do
      its(:user) { is_expected.to eq 'frr' }
      it { is_expected.to be_running }
    end

    describe port(179) do
      it { is_expected.to be_listening }
    end

    describe command('vtysh -c \'show ip bgp sum\'') do
      its(:stdout) { is_expected.to match(%r{192.0.2.2\s+4\s+64497}) }
    end

    describe command('vtysh -c \'show ipv6 bgp sum\'') do
      its(:stdout) { is_expected.to match(%r{2001:DB8::2\s+4\s+64497}i) }
    end
  end
end
