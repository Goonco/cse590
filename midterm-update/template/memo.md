## Problem we are trying to solve

We want to allow all ARP packet and filter IPv4 packet based on their host.

### Wrong Program

```
let eth_type    = &x[0..16] in
let ip_dst      = &x[16..48] in
let ipv4_filter = eth_type ~ 0x0800 in
let arp_filter  = eth_type ~ 0x0806 in
let allow_host  = ip_dst ~ 10.0.0.1 in

(arp_filter + ipv4_filter); allow_host
```

### Right Program

```
let eth_type    = &x[0..16] in
let ip_dst      = &x[16..48] in
let ipv4_filter = eth_type ~ 0x0800 in
let arp_filter  = eth_type ~ 0x0806 in
let allow_host  = ip_dst ~ 10.0.0.1 in

(arp_filter; 1) + (ipv4_filter; allow_host)
```

In standard NetKAT, programmers must mentally track which packets can reach each stage of a policy.

### NetPackat

```
packet Ethernet {
  ethtype: bits[16]
} in

packet IPv4 {
  ip_dst: ip4_addr
  ip_src: ip4_addr
} in

let ipv4_filter : Ethernet = eth_type ~ 0x0800 in
let arp_filter : Eternet = eth_type ~ 0x0806 in
let allow_host : IPv4 = ip_dst ~ 10.0.0.1 in

let policy : Ethernet = (arp_filter + ipv4_filter); allow_host in
policy
```

Compile Error!

```
packet Ethernet {
  ethtype: bits[16]
} in

packet IPv4 {
  ip_dst: ip4_addr
  ip_src: ip4_addr
} in

let ipv4_filter : Ethernet = eth_type ~ 0x0800 in
let arp_filter : Eternet = eth_type ~ 0x0806 in
let allow_host : IPv4 = ip_dst ~ 10.0.0.1 in

let policy : Ethernet = arp_filter + (ipv4_filter; (allow_host as Ethernet<IPv4>)) in
policy
```