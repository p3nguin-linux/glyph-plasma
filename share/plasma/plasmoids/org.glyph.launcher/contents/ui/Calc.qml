import QtQuick

// C
QtObject {
    function evaluate(src) {
        const s = String(src).toLowerCase().replace(/,/g, ".").replace(/×/g, "*").replace(/÷/g, "/");
        const fns = {
            sqrt: Math.sqrt, sin: Math.sin, cos: Math.cos, tan: Math.tan, log: Math.log10, ln: Math.log,
            abs: Math.abs, exp: Math.exp, floor: Math.floor, ceil: Math.ceil, round: Math.round
        };
        let pos = 0;

        function peek() {
            while (pos < s.length && s[pos] === " ") pos++;
            return s[pos];
        }
        function expr() {
            let v = term();
            for (;;) {
                const c = peek();
                if (c === "+") { pos++; v += term(); }
                else if (c === "-") { pos++; v -= term(); }
                else return v;
            }
        }
        function term() {
            let v = power();
            for (;;) {
                const c = peek();
                if (c === "*") { pos++; v *= power(); }
                else if (c === "/") { pos++; v /= power(); }
                else if (c === "%") { pos++; v %= power(); }
                else return v;
            }
        }
        function power() {
            const b = unary();
            if (peek() === "^") { pos++; return Math.pow(b, power()); }
            return b;
        }
        function unary() {
            const c = peek();
            if (c === "-") { pos++; return -unary(); }
            if (c === "+") { pos++; return unary(); }
            return atom();
        }
        function atom() {
            const c = peek();
            if (c === undefined) throw "fin";
            if (c === "(") {
                pos++;
                const v = expr();
                if (peek() !== ")") throw "paréntesis";
                pos++;
                return v;
            }
            const rest = s.slice(pos);
            let m = /^(\d+\.?\d*|\.\d+)/.exec(rest);
            if (m) { pos += m[0].length; return parseFloat(m[0]); }
            m = /^[a-z]+/.exec(rest);
            if (!m) throw "símbolo";
            pos += m[0].length;
            const name = m[0];
            if (name === "pi") return Math.PI;
            if (name === "e") return Math.E;
            if (!fns[name]) throw "función";
            if (peek() !== "(") throw "paréntesis";
            pos++;
            const v = expr();
            if (peek() !== ")") throw "paréntesis";
            pos++;
            return fns[name](v);
        }

        try {
            if (!s.trim()) return "";
            const v = expr();
            if (peek() !== undefined || typeof v !== "number" || !isFinite(v)) return "";
            return String(+v.toPrecision(12));
        } catch (e) {
            return "";
        }
    }
}
