package app.nubcal.mobile;

import android.app.Activity;
import android.os.Bundle;
import android.widget.TextView;

public final class HealthPrivacyActivity extends Activity {
    @Override
    protected void onCreate(Bundle state) {
        super.onCreate(state);
        var message = new TextView(this);
        int padding = Math.round(24 * getResources().getDisplayMetrics().density);
        message.setPadding(padding, padding, padding, padding);
        message.setTextSize(18);
        message.setText("NubCal and Health Connect\n\nNubCal reads step totals and available distance "
                + "to show daily and weekly progress. These records stay on this device and "
                + "are never sent to the AI assistant. Manage permissions in Health Connect. "
                + "Clear NubCal app storage to remove its saved activity.");
        setContentView(message);
    }
}
