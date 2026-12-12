pragma Singleton
import Quickshell

Singleton {
    function tr(text, a0, a1, a2) {
        let out = text
        if (a0 !== undefined) out = out.replace("{0}", a0)
        if (a1 !== undefined) out = out.replace("{1}", a1)
        if (a2 !== undefined) out = out.replace("{2}", a2)
        return out
    }
}
