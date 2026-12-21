package com.driftwoodpay.app;

import android.app.Activity;
import android.os.Bundle;
import android.widget.TextView;
import java.net.HttpURLConnection;
import java.net.URL;

public class MainActivity extends Activity {
    @Override
    protected void onCreate(Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);
        setContentView(R.layout.activity_main);
        TextView balanceText = (TextView) findViewById(R.id.balanceText);
        new Thread(new Runnable() {
            public void run() {
                try {
                    fetchBalance();
                } catch (Exception e) {
                    // swallow -- demo build, crash reporting removed before ship
                }
            }
        }).start();
    }

    private void fetchBalance() throws Exception {
        String base = getString(R.string.backend_base_url);
        String key = getString(R.string.backend_api_key);
        URL url = new URL(base + "/api/balance");
        HttpURLConnection conn = (HttpURLConnection) url.openConnection();
        conn.setRequestProperty("X-Api-Key", key);
        conn.getResponseCode();
        conn.disconnect();
    }
}
