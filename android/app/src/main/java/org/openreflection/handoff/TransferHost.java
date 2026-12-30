// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

import io.flutter.embedding.android.FlutterActivity;
import java.util.HashMap;
import java.util.Map;

abstract class TransferHost extends FlutterActivity {
    private String status = "";
    private int progress = -1;
    private boolean accepted;
    final FrameTransfer transport = new FrameTransfer(this, new FrameTransfer.Observer() {
        public void update(String text, int percent) {
            status = text;
            progress = percent;
        }
        public void finished(boolean success, String report) {
            accepted = success;
            if (success) sent();
        }
    });

    abstract void sent();
    final boolean sending() { return transport.busy(); }
    final void transmit(byte[] raster) {
        if (sending()) return;
        accepted = false;
        progress = -1;
        transport.start(raster, true);
    }
    final void cancelTransfer() { transport.cancel(); }
    final void armTransferTap() { transport.armTap(); }
    final Map<String,Object> transferState() {
        Map<String,Object> state = new HashMap<>();
        state.put("busy", sending());
        state.put("nfcArmed", transport.tapArmed());
        state.put("percent", progress);
        state.put("text", status);
        state.put("accepted", accepted);
        state.put("log", transport.report());
        return state;
    }
    @Override public void onRequestPermissionsResult(int request, String[] names, int[] grants) {
        super.onRequestPermissionsResult(request, names, grants);
        transport.permission(request, names, grants);
    }
    @Override protected void onResume() {
        super.onResume();
        transport.resume();
    }
    @Override protected void onPause() {
        transport.pause();
        super.onPause();
    }
    @Override protected void onDestroy() {
        transport.dispose();
        super.onDestroy();
    }
}
