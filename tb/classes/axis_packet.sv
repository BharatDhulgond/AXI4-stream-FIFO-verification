////////////////////////////////////////////////////////////////////////////////
// File        : axis_packet.sv
// Description : One AXI4-Stream packet = a list of beats, the last beat has
//               TLAST=1. This is the transaction passed between components.
////////////////////////////////////////////////////////////////////////////////

class axis_packet;

    static int unsigned next_id = 0;
    int unsigned        id;

    rand bit [DATA_W-1:0] data[];          // one entry per beat
    int unsigned          max_len = 16;

    constraint len_c {
        data.size() inside {[1:max_len]};
        data.size() dist {1 :/ 10, [2:max_len] :/ 90};   // single-beat packets too
    }

    function new();
        id = next_id++;
    endfunction

    function axis_packet copy();
        axis_packet p = new();
        p.id      = id;
        p.max_len = max_len;
        p.data    = data;
        return p;
    endfunction

    function bit compare(axis_packet other);
        if (other.data.size() != data.size()) return 0;
        foreach (data[i])
            if (other.data[i] !== data[i]) return 0;
        return 1;
    endfunction

    function string convert2string();
        string s = $sformatf("pkt#%0d len=%0d [", id, data.size());
        foreach (data[i]) s = {s, $sformatf(" %0h", data[i])};
        return {s, " ]"};
    endfunction

endclass
