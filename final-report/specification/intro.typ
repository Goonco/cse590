#import "./settings.typ": *

#let code-block = block.with(
  width: 100%,
  fill: rgb("#F6F8FA"),
  stroke: 0.5pt + rgb("#D8DEE4"),
  radius: 4pt,
  inset: 10pt,
  breakable: false,
)

#h1[Introduction]

Consider a policy that passes every ARP packet and passes an IPv4 packet only if its destination is `10.0.0.1`.

#code-block[
  ```text
  let eth_type    = &x[0..16] in
  let ip_dst      = &x[16..48] in
  let ipv4_filter = eth_type = 0x0800 in
  let arp_filter  = eth_type = 0x0806 in
  let allow_host  = ip_dst = 10.0.0.1 in

  (arp_filter + ipv4_filter); allow_host
  ```
]

The policy above tests the bits at `ip_dst` on every packet that survives the first stage, including ARP packets. As a result, it drops an ARP packet whenever those bits differ from `10.0.0.1`. The intended KATch² policy ends with `arp_filter + (ipv4_filter; allow_host)`.

In KATch², a field name can identify a range of bits. Programmers must track which headers are present at each stage of a policy and which fields are meaningful for those headers.
To alleviate this problem, we propose #lang, in which each policy declares the header it operates on. The `as` form lets a policy for an inner header be used within an enclosing packet type.

#code-block[
  ```text
  packet Ethernet {
    eth_type: bits[16]
  } in
  packet IPv4 {
    ip_dst: ip4_addr
    ip_src: ip4_addr
  } in
  let ipv4_filter : Ethernet = eth_type = 0x0800 in
  let arp_filter  : Ethernet = eth_type = 0x0806 in
  let allow_host  : IPv4     = ip_dst = 10.0.0.1 in
  let main : Ethernet =
    arp_filter + (ipv4_filter; (allow_host as Ethernet<IPv4>))
  in
  main
  ```
]

Replacing the body of `main` with `(arp_filter + ipv4_filter); allow_host` causes a type error. The body is checked at `Ethernet`, whereas `allow_host` expects `IPv4`. In the example, `arp_filter` passes ARP packets through. The `ipv4_filter` test selects IPv4 packets, and `as Ethernet<IPv4>` applies `allow_host` to their IPv4 header.

#code-block[
  ```text
  packet Ethernet {
    eth_type: bits[16]
  } in
  packet IPv4 {
    ip_dst: ip4_addr
    ip_src: ip4_addr
  } in
  let ipv4_filter : Ethernet = eth_type = 0x0800 in
  let arp_filter  : Ethernet = eth_type = 0x0806 in
  let allow_host  : IPv4     = ip_dst = 10.0.0.1 in
  let main : Ethernet =
    arp_filter + (ipv4_filter; (allow_host as Ethernet<IPv4>))
  in
  main
  ```
]

#code-block[
  ```text
  let eth_type_0     = &x[0..16] in
  let ip_dst_at_0  = &x[0..32] in
  let ip_src_at_0  = &x[32..64] in

  let ipv4_filter      = eth_type_0 ~ 0x0800 in
  let arp_filter       = eth_type_0 ~ 0x0806 in
  let allow_host       = ip_dst_at_0 ~ 10.0.0.1 in

  let ip_dst_at_16 = &x[16..48] in
  let ip_src_at_16 = &x[48..80] in
  let allow_host_at_16 = ip_dst_at_16 ~ 10.0.0.1 in
  let main = arp_filter + (ipv4_filter; allow_host_at_16) in
  main
  ```
]
