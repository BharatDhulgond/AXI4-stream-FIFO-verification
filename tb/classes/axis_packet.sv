////////////////////////////////////////////////////////////////////////////////
// File        : axis_packet.sv
// Description : One AXI4-Stream packet = a list of beats, the last beat has
//               TLAST=1. This is the transaction passed between components.
//
//  The packet length is randomized with a constraint; the beat data is
//  filled in post_randomize(). (Constraining a dynamic array's size directly
//  is avoided on purpose: Vivado XSim support for it is limited.)
////////////////////////////////////////////////////////////////////////////////

class axis_packet;

    static int unsigned next_id = 0;
    int unsigned        id;

    rand int unsigned     len;             // beats in this packet
    bit [DATA_W-1:0]      data[];          // one entry per beat
    int unsigned          max_len = 16;

    constraint len_c {
        len inside {[1:max_len]};
        len dist {1 :/ 10, [2:max_len] :/ 90};   // single-beat packets too
    }

    function new();
        id = next_id++;
    endfunction

    function void post_randomize();
        data = new[len];
        for (int i = 0; i < len; i++)
            data[i] = $urandom();
    endfunction

    function axis_packet copy();
        axis_packet p = new();
        p.id      = id;
        p.max_len = max_len;
        p.len     = len;
        p.data    = data;
        return p;
    endfunction

    function bit compare(axis_packet other);
        if (other.data.size() != data.size()) return 0;
        for (int i = 0; i < data.size(); i++)
            if (other.data[i] !== data[i]) return 0;
        return 1;
    endfunction

    function string convert2string();
        string s;
        s = $sformatf("pkt#%0d len=%0d [", id, data.size());
        for (int i = 0; i < data.size(); i++)
            s = {s, $sformatf(" %0h", data[i])};
        return {s, " ]"};
    endfunction

endclass
