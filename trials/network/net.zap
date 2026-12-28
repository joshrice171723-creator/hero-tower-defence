opt server_output = "gen/Server.luau"
opt client_output = "gen/Client.luau"
opt manual_event_loop = true
opt write_checks = true

type Row = struct {
    uid: u32(1..),
    code: string.binary(4),
    x: i16,
    y: i16,
    fraction: u16,
    flags: u8(..31),
    heading: u8,
    strike: u8,
    level: u8
}
event Snapshot = {
    from: Server,
    type: Reliable,
    call: SingleSync,
    data: Row[..64]
}
event Attack = {
    from: Client,
    type: Reliable,
    call: SingleSync,
    data: u32(1..10000000)
}
