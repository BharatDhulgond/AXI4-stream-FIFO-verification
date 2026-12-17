////////////////////////////////////////////////////////////////////////////////
// File        : axis_scoreboard.sv
// Description : Queue-based scoreboard. Packets seen on the input side are
//               the expected values, in order. Every packet seen on the
//               output side must match the oldest expected packet
//               (data, length and TLAST position, which also checks ordering).
////////////////////////////////////////////////////////////////////////////////

class axis_scoreboard;

    mailbox #(axis_packet) in2scb;
    mailbox #(axis_packet) out2scb;
    axis_packet            exp_q[$];

    int unsigned match_count = 0;
    int unsigned error_count = 0;
    event        pkt_checked;

    function new(mailbox #(axis_packet) in2scb, mailbox #(axis_packet) out2scb);
        this.in2scb  = in2scb;
        this.out2scb = out2scb;
    endfunction

    task run();
        fork
            collect_expected();
            check_actual();
        join
    endtask

    task collect_expected();
        axis_packet p;
        forever begin
            in2scb.get(p);
            exp_q.push_back(p);
        end
    endtask

    task check_actual();
        axis_packet act, exp;
        forever begin
            out2scb.get(act);
            if (exp_q.size() == 0) begin
                error_count++;
                $error("[SCB] %t : output packet with no expected packet: %s",
                       $time, act.convert2string());
            end
            else begin
                exp = exp_q.pop_front();
                if (act.compare(exp))
                    match_count++;
                else begin
                    error_count++;
                    $error("[SCB] %t : mismatch\n  EXP %s\n  ACT %s",
                           $time, exp.convert2string(), act.convert2string());
                end
            end
            -> pkt_checked;
        end
    endtask

    function void report();
        $display("--------------------------------------------------");
        $display(" SCOREBOARD : packets matched = %0d", match_count);
        $display("              errors          = %0d", error_count);
        $display("              still expected  = %0d", exp_q.size());
        $display("--------------------------------------------------");
    endfunction

endclass
